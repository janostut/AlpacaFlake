"""Fetch Alpaca crypto market data without API keys.

Crypto endpoints are keyless; stock data always needs an API key pair.
Run inside the flake shell: nix develop --command python test_market_data.py
"""

from datetime import datetime, timedelta, timezone

from alpaca.data.historical import CryptoHistoricalDataClient
from alpaca.data.requests import CryptoBarsRequest, CryptoLatestQuoteRequest
from alpaca.data.timeframe import TimeFrame

client = CryptoHistoricalDataClient()  # no keys needed

symbol = "BTC/USD"

quote = client.get_crypto_latest_quote(
    CryptoLatestQuoteRequest(symbol_or_symbols=symbol)
)[symbol]
print(f"{symbol} latest quote: bid {quote.bid_price}, ask {quote.ask_price}")

bars = client.get_crypto_bars(
    CryptoBarsRequest(
        symbol_or_symbols=symbol,
        timeframe=TimeFrame.Day,
        start=datetime.now(timezone.utc) - timedelta(days=5),
    )
).df
print(f"\nDaily bars, last 5 days ({len(bars)} rows):")
print(bars[["open", "high", "low", "close", "volume"]])
