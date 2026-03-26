import asyncio
from tnet import ZMQSubscriber


class TCPParams:
    url = "tcp://127.0.0.1:5555"


async def main():
    async with ZMQSubscriber(TCPParams()) as sub:
        sub.subscribe(b"trade")
        while True:
            topic, data = sub.recv_multipart()
            print(topic, data)


asyncio.run(main())
