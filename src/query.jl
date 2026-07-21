module Query

using ..EGrabber: LibEGrabber, _check, _std_string_to_julia, _to_bool8, _with_std_string

export attributes, features, features_of, categories, categories_of, enum_entries
export available, readable, writeable, implemented, command, done
export interfaces, source, xml, info, declared

function _handler(f, args...; label::AbstractString="query")
    builder = Ref{LibEGrabber.Eur_query_GenApiQueryBuilder}()
    _check(f(args..., builder), label)
    try
        return _with_std_string() do str
            _check(LibEGrabber.euquery_GenApiQueryBuilder_string(builder[], str), "query.string")
            _std_string_to_julia(str)
        end
    finally
        LibEGrabber.euquery_GenApiQueryBuilder_destroy(builder[])
    end
end

attributes() = _handler(LibEGrabber.euquery_attributes, label="query.attributes")

features(available_only::Bool=true) =
    _handler(LibEGrabber.euquery_featuresFb8, _to_bool8(available_only), label="query.features")

features_of(category::AbstractString, available_only::Bool=true) =
    _handler(LibEGrabber.euquery_featuresOfFccpb8, category, _to_bool8(available_only), label="query.features_of")

categories(available_only::Bool=true) =
    _handler(LibEGrabber.euquery_categoriesFb8, _to_bool8(available_only), label="query.categories")

categories_of(category::AbstractString, available_only::Bool=true) =
    _handler(LibEGrabber.euquery_categoriesOfFccpb8, category, _to_bool8(available_only), label="query.categories_of")

enum_entries(feature::AbstractString, available_only::Bool=true) =
    _handler(LibEGrabber.euquery_enumEntriesFccpb8, feature, _to_bool8(available_only), label="query.enum_entries")

available(feature::AbstractString) =
    _handler(LibEGrabber.euquery_availableFccp, feature, label="query.available")

readable(feature::AbstractString) =
    _handler(LibEGrabber.euquery_readableFccp, feature, label="query.readable")

writeable(feature::AbstractString) =
    _handler(LibEGrabber.euquery_writeableFccp, feature, label="query.writeable")

implemented(feature::AbstractString) =
    _handler(LibEGrabber.euquery_implementedFccp, feature, label="query.implemented")

command(feature::AbstractString) =
    _handler(LibEGrabber.euquery_commandFccp, feature, label="query.command")

done(feature::AbstractString) =
    _handler(LibEGrabber.euquery_doneFccp, feature, label="query.done")

interfaces(feature::AbstractString) =
    _handler(LibEGrabber.euquery_interfacesFccp, feature, label="query.interfaces")

source(feature::AbstractString) =
    _handler(LibEGrabber.euquery_sourceFccp, feature, label="query.source")

xml() = _handler(LibEGrabber.euquery_xml, label="query.xml")

info(feature::AbstractString, what::AbstractString) =
    _handler(LibEGrabber.euquery_infoFccpccp, feature, what, label="query.info")

declared() = _handler(LibEGrabber.euquery_declared, label="query.declared")

end

const query = Query

export Query, query
