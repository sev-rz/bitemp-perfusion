// bitemp perfusion full clinical master controller
// team 21 capstone project

#include <SPI.h>
#include <Adafruit_GFX.h>
#include <Adafruit_ILI9341.h>
#include <OneWire.h>
#include <DallasTemperature.h>

// digital pin definitions
#define PIN_TEMP_BUS    2 
#define PIN_FLOW_PV     3 
#define PIN_FLOW_HA     18 
#define PIN_BUBBLE_SENS 19  
#define PIN_BTN_START   20  
#define PIN_BTN_MODE    21  
#define PIN_ERR_LED     22  

// pwm output pins
#define PIN_PUMP_PV     4   
#define PIN_PUMP_HA     5   
#define PIN_PUMP_WATER  6   
#define PIN_HEATER      7   
#define PIN_CHILLER     8   
#define PIN_VALVE       9   

// analog pin definitions (sensor emulation)
#define PIN_PRES_PV1    A0
#define PIN_PRES_PV2    A1
#define PIN_PRES_HA1    A2
#define PIN_PRES_HA2    A3
#define PIN_DO_ART      A4
#define PIN_DO_VEN      A5
#define PIN_PH_1        A6
#define PIN_PH_2        A7

// screen pins
#define TFT_CS 53
#define TFT_DC 49
#define TFT_RST 48

// system states
enum PerfusionState { STANDBY, HOPE_MODE, REWARMING_RAMP, NMP_MODE, CRITICAL_ERROR };
PerfusionState currentState = STANDBY;
String stateString = "STANDBY";
volatile bool bubbleDetected = false; 

// physiological targets
float targetTemp = 0.0;
float targetFlowPV = 0.0, targetFlowHA = 0.0;
float targetPresPV = 5.0; // pv should not exceed 5 mmhg during hope

// live sensor data arrays and variables
float temps[3] = {0.0, 0.0, 0.0}; // 0: perfusate, 1: bath, 2: organ surface
float pres[4]  = {0.0, 0.0, 0.0, 0.0}; // pv1, pv2, ha1, ha2
float do_art = 0.0, do_ven = 0.0, oxygenExtractionRatio = 0.0;
float ph[2] = {0.0, 0.0};

// flow interrupt tracking
volatile unsigned long flowPulsePV = 0;
volatile unsigned long flowPulseHA = 0;
float currentFlowPV = 0.0, currentFlowHA = 0.0;
float flowCalFactor = 7.5; 

// timing 
unsigned long previousMasterMillis = 0;
unsigned long previousSerialMillis = 0;
unsigned long previousRampMillis = 0;
unsigned long lastFlowMillis = 0;
unsigned long lastTempRequest = 0;
const long masterLoopInterval = 100; // 10hz
const long serialUpdateInterval = 1000; // 1hz

// pid heater variables
float integralError = 0;
float previousError = 0;
float Kp = 10.0, Ki = 0.5, Kd = 2.0;

// objects
Adafruit_ILI9341 tft = Adafruit_ILI9341(TFT_CS, TFT_DC, TFT_RST);
OneWire oneWire(PIN_TEMP_BUS);
DallasTemperature sensors(&oneWire);
bool tempRequestPending = false;
int tempDelayInMillis = 0;

void setup() {
  Serial.begin(9600); 
  
  // configure outputs
  pinMode(PIN_PUMP_PV, OUTPUT);   analogWrite(PIN_PUMP_PV, 0);
  pinMode(PIN_PUMP_HA, OUTPUT);   analogWrite(PIN_PUMP_HA, 0);
  pinMode(PIN_PUMP_WATER, OUTPUT);analogWrite(PIN_PUMP_WATER, 0);
  pinMode(PIN_HEATER, OUTPUT);    analogWrite(PIN_HEATER, 0);
  pinMode(PIN_CHILLER, OUTPUT);   analogWrite(PIN_CHILLER, 0);
  pinMode(PIN_VALVE, OUTPUT);     digitalWrite(PIN_VALVE, LOW);
  pinMode(PIN_ERR_LED, OUTPUT);   digitalWrite(PIN_ERR_LED, LOW);
  
  // configure inputs
  pinMode(PIN_BTN_START, INPUT_PULLUP);
  pinMode(PIN_BTN_MODE, INPUT_PULLUP);
  pinMode(PIN_FLOW_PV, INPUT);
  pinMode(PIN_FLOW_HA, INPUT);
  pinMode(PIN_BUBBLE_SENS, INPUT_PULLUP);
  
  // attach critical hardware interrupts
  attachInterrupt(digitalPinToInterrupt(PIN_FLOW_PV), countFlowPV, RISING);
  attachInterrupt(digitalPinToInterrupt(PIN_FLOW_HA), countFlowHA, RISING);
  attachInterrupt(digitalPinToInterrupt(PIN_BUBBLE_SENS), triggerBubbleAlarm, FALLING); // immediate response
  
  setupScreen();
  sensors.begin();
  sensors.setWaitForConversion(false); 
  tempDelayInMillis = 750 / (1 << (12 - sensors.getResolution()));
  
  Serial.println("clinical system initialized.");
}

void loop() {
  // safety override: bubble interrupt flag check
  if (bubbleDetected && currentState != CRITICAL_ERROR) {
    executeEmergencyShutdown("BUBBLE DETECTED");
  }

  unsigned long currentMillis = millis();

  // 1. master control sequence (10hz)
  if (currentMillis - previousMasterMillis >= masterLoopInterval) {
    previousMasterMillis = currentMillis;

    readAllAnalogSensors();
    readTemperature();
    readFlow();
    calculateMetabolics();

    // structural safety validation
    if (pres[0] > 12.0 || pres[2] > 80.0 || temps[0] > 40.0) {
      executeEmergencyShutdown("PRESSURE/TEMP OVERRIDE");
    }

    // finite state machine logic
    switch (currentState) {
      case STANDBY: 
        targetTemp = 0; 
        targetFlowPV = 0; 
        targetFlowHA = 0; 
        digitalWrite(PIN_VALVE, LOW); 
        break;
        
      case HOPE_MODE: 
        targetTemp = 8.0; 
        // pressure-feedback flow limitation for portal vein (max 5mmhg)
        if (pres[0] < targetPresPV) targetFlowPV = 150;
        else targetFlowPV = 50; // auto-reduce flow if pressure hits limit
        targetFlowHA = 0; 
        digitalWrite(PIN_VALVE, LOW); 
        break;
        
      case REWARMING_RAMP: 
        // 0.5C per minute ramp logic (0.5 / 60 seconds = 0.0083C per second)
        if (currentMillis - previousRampMillis >= 1000) {
          if (targetTemp < 37.0) targetTemp += 0.0083;
          previousRampMillis = currentMillis;
        }
        targetFlowPV = 500; 
        targetFlowHA = 100;
        
        if (temps[0] >= 37.0) { 
          currentState = NMP_MODE; 
          stateString = "NMP"; 
        }
        break;
        
      case NMP_MODE: 
        targetTemp = 37.0; 
        targetFlowPV = 800;  // typical nmp pv flow
        targetFlowHA = 400;  // typical nmp ha flow
        digitalWrite(PIN_VALVE, HIGH); // open arterial routing
        break;
        
      case CRITICAL_ERROR: 
        targetTemp = 0; targetFlowPV = 0; targetFlowHA = 0; 
        digitalWrite(PIN_VALVE, LOW); 
        digitalWrite(PIN_ERR_LED, HIGH); 
        break;
    }

    // apply hardware commands
    updateThermalPID(temps[0], targetTemp);
    setPumpOutputs();
    checkUserInputs();
    checkSerialCommands();
  }

  // 2. data export and ui (1hz)
  if (currentMillis - previousSerialMillis >= serialUpdateInterval) {
    previousSerialMillis = currentMillis;
    updateScreen(); 
    
    // send comprehensive json telemetry
    Serial.print("{\"state\":\""); Serial.print(stateString);
    Serial.print("\",\"temp_perf\":"); Serial.print(temps[0], 1);
    Serial.print(",\"flow_pv\":"); Serial.print(currentFlowPV);
    Serial.print(",\"flow_ha\":"); Serial.print(currentFlowHA);
    Serial.print(",\"pres_pv\":"); Serial.print(pres[0]);
    Serial.print(",\"oer\":"); Serial.print(oxygenExtractionRatio);
    Serial.println("}");
  }
}

// --- hardware interrupt routines (must be extremely fast) ---
void countFlowPV() { flowPulsePV++; }
void countFlowHA() { flowPulseHA++; }
void triggerBubbleAlarm() { 
  // immediately cut hardware power pins to prevent air embolism
  analogWrite(PIN_PUMP_PV, 0);
  analogWrite(PIN_PUMP_HA, 0);
  analogWrite(PIN_HEATER, 0);
  bubbleDetected = true; 
}

// --- sensor acquisition ---
void readAllAnalogSensors() {
  // map 10-bit analog values to physical constraints based on calibration
  pres[0] = map(analogRead(PIN_PRES_PV1), 0, 1023, 0, 20); // mmhg
  pres[1] = map(analogRead(PIN_PRES_PV2), 0, 1023, 0, 20); 
  pres[2] = map(analogRead(PIN_PRES_HA1), 0, 1023, 0, 120); // arterial pressure is higher
  pres[3] = map(analogRead(PIN_PRES_HA2), 0, 1023, 0, 120);
  
  do_art = map(analogRead(PIN_DO_ART), 0, 1023, 0, 100); // oxygen saturation %
  do_ven = map(analogRead(PIN_DO_VEN), 0, 1023, 0, 100);
  
  ph[0] = map(analogRead(PIN_PH_1), 0, 1023, 0, 140) / 10.0; // 0.0 to 14.0 ph
  ph[1] = map(analogRead(PIN_PH_2), 0, 1023, 0, 140) / 10.0;
}

void readTemperature() {
  unsigned long currentMillis = millis();
  if (!tempRequestPending) {
    sensors.requestTemperatures(); 
    lastTempRequest = currentMillis;
    tempRequestPending = true;
  }
  if (tempRequestPending && (currentMillis - lastTempRequest >= tempDelayInMillis)) {
    // read all three sensors on the bus
    temps[0] = sensors.getTempCByIndex(0);
    temps[1] = sensors.getTempCByIndex(1);
    temps[2] = sensors.getTempCByIndex(2);
    tempRequestPending = false; 
  }
}

void readFlow() {
  unsigned long currentMillis = millis();
  if (currentMillis - lastFlowMillis >= 1000) {
    noInterrupts();
    unsigned long pulsesPV = flowPulsePV; flowPulsePV = 0;
    unsigned long pulsesHA = flowPulseHA; flowPulseHA = 0;
    interrupts();
    
    currentFlowPV = (pulsesPV / flowCalFactor) * 1000;
    currentFlowHA = (pulsesHA / flowCalFactor) * 1000;
    lastFlowMillis = currentMillis;
  }
}

void calculateMetabolics() {
  // calculate oxygen extraction ratio (oer)
  // expected normal is ~37% extraction
  if (do_art > 0) {
    oxygenExtractionRatio = ((do_art - do_ven) / do_art) * 100.0;
  } else {
    oxygenExtractionRatio = 0;
  }
}

// --- actuator control ---
void setPumpOutputs() {
  if (currentState == CRITICAL_ERROR) return;

  // convert required ml/min to pump pwm logic (assuming 1500ml/min max capacity per pump)
  int pwmPV = constrain(map(targetFlowPV, 0, 1500, 0, 255), 0, 255);
  int pwmHA = constrain(map(targetFlowHA, 0, 1500, 0, 255), 0, 255);
  
  analogWrite(PIN_PUMP_PV, pwmPV);
  analogWrite(PIN_PUMP_HA, pwmHA);
  
  // water pump for the heat exchanger runs constantly unless standby
  if (targetTemp > 0) analogWrite(PIN_PUMP_WATER, 128);
  else analogWrite(PIN_PUMP_WATER, 0);
}

void updateThermalPID(float current, float target) {
  if (currentState == CRITICAL_ERROR || target == 0) { 
    analogWrite(PIN_HEATER, 0); 
    analogWrite(PIN_CHILLER, 0);
    return; 
  }

  // standard pid logic
  float error = target - current;
  integralError += error * (masterLoopInterval / 1000.0);
  float derivativeError = (error - previousError) / (masterLoopInterval / 1000.0);
  
  float output = (Kp * error) + (Ki * integralError) + (Kd * derivativeError);
  previousError = error;

  // route output to either heater or chiller peltier
  if (output > 0) {
    int heaterPWM = constrain(output, 0, 255);
    analogWrite(PIN_HEATER, heaterPWM);
    analogWrite(PIN_CHILLER, 0);
  } else {
    int chillerPWM = constrain(abs(output), 0, 255);
    analogWrite(PIN_HEATER, 0);
    analogWrite(PIN_CHILLER, chillerPWM);
  }
}

void executeEmergencyShutdown(String reason) {
  currentState = CRITICAL_ERROR;
  stateString = "ALARM";
  targetTemp = 0; 
  targetFlowPV = 0; 
  targetFlowHA = 0;
  analogWrite(PIN_PUMP_PV, 0);
  analogWrite(PIN_PUMP_HA, 0);
  analogWrite(PIN_HEATER, 0);
  analogWrite(PIN_CHILLER, 0);
  digitalWrite(PIN_VALVE, LOW); 
  digitalWrite(PIN_ERR_LED, HIGH); 
  Serial.println("SHUTDOWN EXECUTED: " + reason);
}

// --- user interface ---
void checkUserInputs() {
  if (digitalRead(PIN_BTN_START) == LOW && currentState == STANDBY) { 
    currentState = HOPE_MODE; stateString = "HOPE"; delay(200); 
  }
  if (digitalRead(PIN_BTN_MODE) == LOW && currentState == HOPE_MODE) { 
    currentState = REWARMING_RAMP; stateString = "REWARM"; previousRampMillis = millis(); delay(200); 
  }
}

void checkSerialCommands() {
  if (Serial.available() > 0) {
    String command = Serial.readStringUntil('\n');
    command.trim();
    if (command == "CMD:HOPE" && currentState == STANDBY) { currentState = HOPE_MODE; stateString = "HOPE"; } 
    else if (command == "CMD:REWARM" && currentState == HOPE_MODE) { currentState = REWARMING_RAMP; stateString = "REWARM"; previousRampMillis = millis(); }
    else if (command == "CMD:STANDBY") { currentState = STANDBY; stateString = "STANDBY"; }
  }
}

void setupScreen() {
  tft.begin();
  tft.setRotation(1); 
  tft.fillScreen(ILI9341_BLACK);
}

void updateScreen() {
  tft.fillRect(90, 20, 200, 160, ILI9341_BLACK);
  tft.setTextSize(2);
  tft.setTextColor(ILI9341_CYAN); tft.setCursor(10, 20); tft.print("Mode: "); tft.setTextColor(ILI9341_WHITE); tft.println(stateString);
  tft.setTextColor(ILI9341_CYAN); tft.setCursor(10, 50); tft.print("Temp: "); tft.setTextColor(ILI9341_WHITE); tft.print(temps[0], 1); tft.println(" C");
  tft.setTextColor(ILI9341_CYAN); tft.setCursor(10, 80); tft.print("PV F: "); tft.setTextColor(ILI9341_WHITE); tft.print(currentFlowPV); tft.println(" mL");
  tft.setTextColor(ILI9341_CYAN); tft.setCursor(10, 110); tft.print("HA F: "); tft.setTextColor(ILI9341_WHITE); tft.print(currentFlowHA); tft.println(" mL");
  tft.setTextColor(ILI9341_CYAN); tft.setCursor(10, 140); tft.print("OER:  "); tft.setTextColor(ILI9341_WHITE); tft.print(oxygenExtractionRatio, 1); tft.println(" %");
}