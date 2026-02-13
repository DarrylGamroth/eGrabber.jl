using Clang.Generators

cd(@__DIR__)

include_dir = "/opt/euresys/egrabber/include"

# wrapper generator options
options = load_options(joinpath(@__DIR__, "generator.toml"))

args = get_default_args()
push!(args, "-I$include_dir")
push!(args, "-I" * joinpath(include_dir, "internal"))
push!(args, "-DEURESYS_DISABLE_LONG_SYMBOLS")
push!(args, "-include")
push!(args, joinpath(include_dir, "GenTL_v1_6.h"))
push!(args, "-include")
push!(args, joinpath(include_dir, "GenTL_EuresysCustom.h"))

headers = [
    joinpath(include_dir, "internal", "generated", "cEGrabberTypes.generated.h"),
    joinpath(include_dir, "internal", "generated", "cEGrabber.generated.h"),
]

# create context
ctx = create_context(headers, args, options)

# run generator
build!(ctx)

# refresh Julia files derived from egrabber/generated/*.py in the wheel
python = get(ENV, "PYTHON", "python3")
script = joinpath(@__DIR__, "gen-generated-files.py")
wheel = get(ENV, "EGRABBER_PY_WHL", "")

if isfile(script)
    cmd = isempty(wheel) ? `$python $script` : `$python $script --wheel $wheel`
    run(cmd)
else
    @warn "Skipping Python-generated sync; script not found" script
end
