module Action

using ..EGrabber: LibEGrabber, _check, _std_string_to_julia, _with_std_string

export declare_integer, declare_float, declare_string, undeclare

function _handler(f; label::AbstractString="action")
    builder = Ref{LibEGrabber.Eur_action_GenApiActionBuilder}()
    _check(f(builder), label)
    try
        return _with_std_string() do str
            _check(LibEGrabber.euaction_GenApiActionBuilder_string(builder[], str), "action.string")
            _std_string_to_julia(str)
        end
    finally
        LibEGrabber.euaction_GenApiActionBuilder_destroy(builder[])
    end
end

declare_integer() = _handler(LibEGrabber.euaction_declareInteger, label="action.declare_integer")
declare_float() = _handler(LibEGrabber.euaction_declareFloat, label="action.declare_float")
declare_string() = _handler(LibEGrabber.euaction_declareString, label="action.declare_string")
undeclare() = _handler(LibEGrabber.euaction_undeclare, label="action.undeclare")

end

const action = Action

export Action, action
