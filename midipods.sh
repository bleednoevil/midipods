#!/bin/bash

# A Prototype/Evolution Derivative Codebase of BloodyPods

PRED='eventMessage CONTAINS "AVRCP Next Track" || eventMessage CONTAINS "AVRCP Previous Track" || eventMessage CONTAINS "Payload" || eventMessage CONTAINS "AVRCP Play"'

current_index=0
total_payloads=100
loaded_payload=""
loaded_cmd=""

# Define payloads 0–99, or as many as you can think of.
# declare -A payloads
# Define payloads 0–9 (MIDI examples)

payloads[0]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 36 120 200'   # Kick
payloads[1]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 38 120 200'   # Snare
payloads[2]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 42 100 150'   # Closed Hat
payloads[3]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 46 100 150'   # Open Hat
payloads[4]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 49 110 200'   # Crash

payloads[5]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 60 127 250'   # C4 Lead
payloads[6]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 62 127 250'   # D4 Lead
payloads[7]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 64 127 250'   # E4 Lead
payloads[8]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 67 127 250'   # G4 Lead
payloads[9]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 69 127 250'   # A4 Lead

payloads[10]='sendmidi dev "Your_MIDI_Output_Port" ch 1 cc 74 127'        # Filter Open
payloads[11]='sendmidi dev "Your_MIDI_Output_Port" ch 1 cc 74 0'          # Filter Close
payloads[12]='sendmidi dev "Your_MIDI_Output_Port" ch 1 cc 1 127'         # Mod Wheel Max
payloads[13]='sendmidi dev "Your_MIDI_Output_Port" ch 1 cc 1 0'           # Mod Wheel Min

payloads[14]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 72 120 300'  # High Lead
payloads[15]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 74 120 300'
payloads[16]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 76 120 300'
payloads[17]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 79 120 300'

payloads[18]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 48 127 400'  # Bass hit
payloads[19]='sendmidi dev "Your_MIDI_Output_Port" ch 1 note on 24 127 500'  # Sub bass drop

# Generate remaining payloads with simple echo commands
for i in $(seq 10 $((total_payloads-1))); do
  payloads[$i]="echo \"Payload $i executed at \$(date)\" >> ~/midipods_log.txt"
done

# Function to load/arm payload (not execute yet)
arm_payload() {
  ts=$(date '+%Y-%m-%d %H:%M:%S')
  loaded_payload="Payload $current_index"
  loaded_cmd="${payloads[$current_index]}"
  echo "$ts  [ARMED] $loaded_payload → waiting for AVRCP Play"
}

# Function to execute loaded payload
execute_payload() {
  ts=$(date '+%Y-%m-%d %H:%M:%S')
  if [[ -n "$loaded_cmd" ]]; then
    echo "$ts  [EXECUTE] $loaded_payload"
    eval "$loaded_cmd" &
    loaded_payload=""
    loaded_cmd=""
  else
    echo "$ts  [INFO] AVRCP Play seen but no payload armed"
  fi
}

# Monitor log stream
/usr/bin/log stream --style syslog --info --predicate "$PRED" \
| while IFS= read -r line; do
  ts=$(date '+%Y-%m-%d %H:%M:%S')

  # Direct trigger if "Payload##" found in log
  if [[ "$line" =~ Payload([0-9]{1,3}) ]]; then
    num="${BASH_REMATCH[1]}"
    if (( num >= 0 && num < total_payloads )); then
      current_index=$num
      echo "$ts  [NEXT] Jumped to Payload $current_index"
      arm_payload
    fi
    continue
  fi

  # Next Track → increment payload
  if [[ "$line" == *"AVRCP Next Track"* ]]; then
    if (( current_index < total_payloads-1 )); then
      ((current_index++))
    fi
    echo "$ts  [NEXT] Switched to Payload $current_index"
    arm_payload
    continue
  fi

  # Previous Track → decrement payload
  if [[ "$line" == *"AVRCP Previous Track"* ]]; then
    if (( current_index > 0 )); then
      ((current_index--))
    fi
    echo "$ts  [NEXT] Switched to Payload $current_index"
    arm_payload
    continue
  fi

  # Play → execute loaded payload
  if [[ "$line" == *"AVRCP Play"* ]]; then
    execute_payload
    continue
  fi
done