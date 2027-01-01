"""
Utility functions for QuantumHybridML.

This module provides helper functions for error handling, logging, and CUDA management.
"""
module Utils

using Yao
using Logging
const MAX_QUBITS = 20

"""
    check_cuda_available() -> Bool

Check if CUDA is available for quantum operations.
Returns true if CUDA is available, false otherwise.
"""
function check_cuda_available()::Bool
    extension = Base.get_extension(parentmodule(@__MODULE__), :QuantumHybridMLCuYaoExt)
    return extension !== nothing && extension.cuda_available()
end

"""
    safe_cuda_apply(f, reg)

CPU by default; GPU is optional and requires an explicitly loaded CuYao extension.
"""
function safe_cuda_apply(f, reg)
    if check_cuda_available()
        extension = Base.get_extension(parentmodule(@__MODULE__), :QuantumHybridMLCuYaoExt)
        try
            return extension.cuda_apply(f, copy(reg))
        catch e
            @warn "Optional CUDA execution failed; using CPU" exception=(e, catch_backtrace())
        end
    end
    return f(reg)
end

"""
    validate_qubit_count(nqubits::Int) -> Nothing

Validate that the number of qubits is within reasonable bounds.
Throws ArgumentError if invalid.
"""
function validate_qubit_count(nqubits::Int)
    if nqubits < 1
        throw(ArgumentError("Number of qubits must be at least 1, got $nqubits"))
    end
    # Allow up to 20 qubits (configurable limit)
    if nqubits > MAX_QUBITS
        throw(ArgumentError("Number of qubits exceeds practical limit of $MAX_QUBITS, got $nqubits"))
    end
end

"""
    validate_input_dimension(input::AbstractArray, expected::Int) -> Nothing

Validate that input dimensions match expected values.
"""
function validate_input_dimension(input::AbstractArray, expected::Int)
    if size(input, 1) != expected
        throw(DimensionMismatch(
            "Input dimension mismatch: expected $expected, got $(size(input, 1))"
        ))
    end
end

# Export public functions
export check_cuda_available, safe_cuda_apply, validate_qubit_count, validate_input_dimension

end # module Utils

