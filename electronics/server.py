from flask import Flask, jsonify, request, send_file
import serial
import threading
import json
import time
import os

app = Flask(__name__)

# hardware config
# set to arduino port (com3 win, /dev/ttyacm0 nix)
SERIAL_PORT = 'COM3' 
BAUD_RATE = 9600
ser = None
sim_mode = False

# live state dict
# updated by bg thread
latest_data = {
    "state": "STANDBY",
    "temp": 22.0,
    "flow": 0,
    "pres": 0.0,
    "targetT": 0,
    "targetF": 0
}

# init usb connection
def connect_serial():
    global ser, sim_mode
    try:
        ser = serial.Serial(SERIAL_PORT, BAUD_RATE, timeout=1)
        print(f"[ok] connected to arduino on {SERIAL_PORT}")
        sim_mode = False
    except serial.SerialException:
        print(f"[warn] arduino not found on {SERIAL_PORT}. sim mode active.")
        sim_mode = True

# background serial reader
def read_from_arduino():
    global latest_data
    while True:
        if not sim_mode and ser and ser.is_open:
            try:
                # read raw bytes
                line = ser.readline().decode('utf-8').strip()
                if line:
                    # parse json payload
                    data = json.loads(line)
                    # sync state
                    latest_data.update(data)
            except json.JSONDecodeError:
                # drop bad payload
                pass 
            except Exception as e:
                print(f"[error] serial read failed: {e}")
        else:
            # throttle sim loop
            time.sleep(0.1)

# serve frontend ui
@app.route('/')
def index():
    # serve html payload
    file_path = 'website.html'
    if os.path.exists(file_path):
        return send_file(file_path)
    return "error: website.html not found.", 404

# polling endpoint
@app.route('/api/status', methods=['GET'])
def get_status():
    # dump state to ui
    return jsonify(latest_data)

# command handler
@app.route('/api/command', methods=['POST'])
def send_command():
    data = request.json
    token = data.get('token', '')
    cmd = data.get('command', '')

    # verify auth token
    if token != "BiTempSecure2026":
        print("[sec] unauthorized access blocked.")
        return jsonify({"error": "unauthorized"}), 401

    # format instruction
    command_string = f"CMD:{cmd}\n"
    
    if not sim_mode and ser and ser.is_open:
        try:
            # transmit to hardware
            ser.write(command_string.encode('utf-8'))
            print(f"[hw] sent: {command_string.strip()}")
        except Exception as e:
            return jsonify({"error": f"tx failed: {str(e)}"}), 500
    else:
        # mock hardware state
        print(f"[sim] mock cmd executed: {command_string.strip()}")
        latest_data["state"] = cmd

    return jsonify({"status": "success", "command_sent": cmd})

if __name__ == '__main__':
    # setup hardware
    connect_serial()
    
    # spawn listener thread
    listener_thread = threading.Thread(target=read_from_arduino, daemon=True)
    listener_thread.start()
    
    # boot server
    print("\n--- bitemp gateway ---")
    print("server active at http://localhost:5000")
    app.run(host='0.0.0.0', port=5000, debug=False)