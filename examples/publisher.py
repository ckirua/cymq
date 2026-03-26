import asyncio
from tnet import ZMQPublisher


class TCPParams:
    url = "tcp://127.0.0.1:5555"


async def main():
    async with ZMQPublisher(
        TCPParams(), b"300"
    ) as pub:
        while True:
            pub.send_multipart(b"trade", b'{"s":"BTCUSDT","p":"68000"}')
            await asyncio.sleep(1)


asyncio.run(main())
