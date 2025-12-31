# Prologue file

GC_GENTL_HEADER_VERSION_CODE(major, minor, subminor) = ((major << 24) + (minor << 16) + subminor)
const NULL = C_NULL
GC_IMPORT_EXPORT(x) = x
const GC_CALLTYPE = 0
IMAGE_CONVERT_INPUT_V1(w, h, p, f, b, l) = (w, h, p, f, b, l, 0, 0, 1, 0, 0, 0)
IMAGE_CONVERT_OUTPUT_V1(w, h, p, f, c, o, q, s) = (w, h, p, f, c, o, 1, q, s)

@static if Sys.islinux()
    const libegrabber = "libegrabber.so"
elseif Sys.iswindows()
    const libegrabber = "egrabber.dll"
elseif Sys.isapple()
    const libegrabber = "libegrabber.dylib"
else
    error("Unsupported OS")
end
