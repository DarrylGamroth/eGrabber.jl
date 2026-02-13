# Generated Source Files

This project tracks several Julia source files generated from the eGrabber Python wheel modules under `egrabber/generated/`.

## Regenerate

From the repository root:

```bash
python3 gen/gen-generated-files.py
```

`gen/gen-bindings.jl` also runs this script automatically after `build!(ctx)`.

The script auto-detects the newest wheel under:

`/opt/euresys/egrabber-linux-x86_64-*/python/egrabber-*.whl`

You can also pin a wheel explicitly:

```bash
python3 gen/gen-generated-files.py --wheel /path/to/egrabber-26.01.0.2-py2.py3-none-any.whl
```

Or via environment variable:

```bash
EGRABBER_PY_WHL=/path/to/egrabber-26.01.0.2-py2.py3-none-any.whl python3 gen/gen-generated-files.py
```

## Files Generated

- `src/constants.jl` from `egrabber/generated/constants.py`
- `src/pixelformats.jl` from `egrabber/generated/pixelformats.py` (currently restricted to `PFNC_[A-Z0-9_]+` names to preserve the existing exported surface)
- `src/info.jl` from `egrabber/generated/info.py`
- `src/errors_generated.jl` from `egrabber/generated/errors.py`
- `src/errors_genapi_messages.jl` from `egrabber/generated/errors.py`
