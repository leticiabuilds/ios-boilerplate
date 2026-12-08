"""Reads .env.server.<env>."""
from configure import ROOT, ConfigError, parse


def load(env, required):
    path = ROOT / f".env.server.{env}"
    if not path.exists():
        raise ConfigError(f"{path.name} missing: copy .env.server.example and fill it in")
    values = parse(path, "=")
    missing = [key for key in required if not values.get(key)]
    if missing:
        raise ConfigError(f"{path.name}: fill in {', '.join(missing)}")
    return values
