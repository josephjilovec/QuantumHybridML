"""
Quantum Feature Map implementation for kernel methods.

This module provides quantum feature maps and kernel functions for quantum-enhanced
machine learning, particularly for quantum support vector machines.
"""
module QuantumFeatureMapModule

using Yao
using LinearAlgebra
using Statistics
using ..Utils

"""
    fractal_feature_map(data::Vector{Float64}, nqubits::Int, nlayers::Int) -> AbstractRegister

Create a fractal-inspired quantum feature map with multiple layers.

# Arguments
- `data::Vector{Float64}`: Input classical data vector
- `nqubits::Int`: Number of qubits
- `nlayers::Int`: Number of encoding layers

# Returns
- `AbstractRegister`: Quantum register with encoded state

# Example
```julia
data = rand(10)
reg = fractal_feature_map(data, 4, 3)
```
"""
function fractal_feature_map(data::Vector{Float64}, nqubits::Int, nlayers::Int)::AbstractRegister
    Utils.validate_qubit_count(nqubits)
    if nlayers < 1
        throw(ArgumentError("Number of layers must be at least 1, got $nlayers"))
    end
    if isempty(data)
        throw(ArgumentError("Input data cannot be empty"))
    end
    
    all(isfinite, data) || throw(ArgumentError("Input data must be finite"))
    # Normalize input data to [0, 1]
    data_min = minimum(data)
    data_max = maximum(data)
    if data_max - data_min < 1e-10
        data_normalized = fill(0.5, length(data))
    else
        data_normalized = (data .- data_min) ./ (data_max - data_min)
    end
    
    # Initialize quantum register
    reg = zero_state(nqubits)
    reg = Utils.safe_cuda_apply(reg) do r
        # Apply fractal-inspired encoding with multiple layers
        for layer in 1:nlayers
            for i in 1:nqubits
                # Scale angles based on fractal level
                level = floor(Int, log2(i + 1))
                data_idx = min(length(data_normalized), i)
                θ = data_normalized[data_idx] / (2^level) * π
                r = r |> put(nqubits, i => Rx(θ))
                r = r |> put(nqubits, i => Ry(θ * π / 2))
            end
            # Entangling layer
            for i in 1:(nqubits-1)
                r = r |> cnot(nqubits, i, i+1)
            end
        end
        return r
    end
    
    return reg
end

"""
    quantum_kernel(x1::Vector{Float64}, x2::Vector{Float64}, nqubits::Int, nlayers::Int) -> Float64

Compute quantum kernel between two data points using quantum feature maps.

# Arguments
- `x1::Vector{Float64}`: First data point
- `x2::Vector{Float64}`: Second data point
- `nqubits::Int`: Number of qubits
- `nlayers::Int`: Number of encoding layers

# Returns
- `Float64`: Kernel value (state overlap)

# Example
```julia
x1 = rand(10)
x2 = rand(10)
kernel_val = quantum_kernel(x1, x2, 4, 3)
```
"""
function quantum_kernel(x1::Vector{Float64}, x2::Vector{Float64}, nqubits::Int, nlayers::Int)::Float64
    length(x1) == length(x2) || throw(DimensionMismatch("Kernel input dimensions must match"))
    state1 = fractal_feature_map(x1, nqubits, nlayers)
    state2 = fractal_feature_map(x2, nqubits, nlayers)
    return _normalized_fidelity(Array(state1.state), Array(state2.state))

end

function _normalized_fidelity(a, b)
    na, nb = norm(a), norm(b)
    isfinite(na) && isfinite(nb) && na > 0 && nb > 0 ||
        throw(ArgumentError("Kernel states must have finite nonzero norm"))
    return clamp(Float64(abs2(dot(vec(a) / na, vec(b) / nb))), 0.0, 1.0)
end

"""
    compute_kernel_matrix(X::Matrix{Float64}, nqubits::Int, nlayers::Int) -> Matrix{Float64}

Generate kernel matrix for all pairs of data points.

# Arguments
- `X::Matrix{Float64}`: Data matrix (features × samples)
- `nqubits::Int`: Number of qubits
- `nlayers::Int`: Number of encoding layers

# Returns
- `Matrix{Float64}`: Kernel matrix (samples × samples)

# Example
```julia
X = rand(10, 100)
K = compute_kernel_matrix(X, 4, 3)
```
"""
function compute_kernel_matrix(X::Matrix{Float64}, nqubits::Int, nlayers::Int)::Matrix{Float64}
    n_samples = size(X, 2)
    K = zeros(Float64, n_samples, n_samples)
    
    Utils.validate_qubit_count(nqubits)
    nlayers >= 1 || throw(ArgumentError("Number of layers must be positive"))
    size(X, 1) > 0 || throw(ArgumentError("Feature dimension must be positive"))
    all(isfinite, X) || throw(ArgumentError("Input data must be finite"))
    states = [Array(fractal_feature_map(X[:, i], nqubits, nlayers).state) for i in 1:n_samples]
    for i in 1:n_samples
        K[i, i] = _normalized_fidelity(states[i], states[i])
        for j in (i+1):n_samples
            k_val = _normalized_fidelity(states[i], states[j])
            K[i, j] = k_val
            K[j, i] = k_val  # Symmetric
        end
    end
    
    return K
end

# Export public functions
export fractal_feature_map, quantum_kernel, compute_kernel_matrix

end # module

