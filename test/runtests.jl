using Aqua
using EGrabber
using Test

include("unit.jl")

@testset "Package quality" begin
    Aqua.test_all(EGrabber)
end

function tests_enabled(name)
    value = lowercase(strip(get(ENV, name, "false")))
    return value in ("1", "true", "yes", "on")
end

run_acquisition_tests = tests_enabled("EGRABBER_ACQUISITION_TESTS")
run_integration_tests =
    tests_enabled("EGRABBER_INTEGRATION_TESTS") || run_acquisition_tests

if run_integration_tests
    include("integration.jl")
end

if run_acquisition_tests
    include("acquisition.jl")
end
