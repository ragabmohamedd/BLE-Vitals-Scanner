import asyncio
import random
import math
import websockets
import json

tick = 0

def generate():
    global tick
    tick += 1
    value = 50 + 40 * math.sin(tick * 0.1)
    value += random.uniform(-3, 3)
    return max(0, min(100, value))

async def handler(websocket, path):
    print("Client connected")
    try:
        while True:
            value = generate()

            int_val = int(value * 10)
            hex_value = int_val.to_bytes(2, byteorder="big").hex()

            data = {
                "value": round(value, 2),
                "hex": hex_value
            }

            await websocket.send(json.dumps(data))
            print(f"Sent: {data}")

            await asyncio.sleep(1)

    except Exception as e:
        print("Client disconnected:", e)

async def main():
    async with websockets.serve(handler, "0.0.0.0", 8765):
        print("Simulator running on ws://0.0.0.0:8765")
        await asyncio.Future()

asyncio.run(main())