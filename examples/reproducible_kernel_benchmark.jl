"""Small CPU-only matched kernel-ridge benchmark; no claimed quantum advantage."""
using QuantumHybridML
using Random
using LinearAlgebra
using Statistics

const NTRAIN = 32
const NTEST = 16
const FEATURES = 4
const QUBITS = 4
const LAYERS = 2
const RIDGE = 0.1
const RBF_GAMMA = 0.25
const SEEDS = (11, 23, 47)

function experiment(seed, method)
    rng = MersenneTwister(seed)
    X = randn(rng, FEATURES, NTRAIN + NTEST)
    # Synthetic nonlinear binary target, independent of kernel and fit.
    y = [X[1,i] * X[2,i] + 0.25 * X[3,i] >= 0 ? 1.0 : -1.0 for i in axes(X,2)]
    computation = @timed begin
        K = if method == "fidelity"
            compute_kernel_matrix(X, QUBITS, LAYERS)
        elseif method == "rbf"
            [exp(-RBF_GAMMA * sum(abs2, X[:,i] - X[:,j])) for i in axes(X,2), j in axes(X,2)]
        else
            error("Unknown kernel")
        end
        train = 1:NTRAIN
        test = NTRAIN+1:NTRAIN+NTEST
        # Fixed regularization, same classifier, no test-set tuning.
        coefficients = (K[train, train] + RIDGE * I) \ y[train]
        predictions = ifelse.(K[test, train] * coefficients .>= 0, 1.0, -1.0)
        mean(predictions .== y[test])
    end
    return (computation.value, computation.time, computation.bytes)
end

function main(output)
    # Warm each method once (excluded from measurements).
    for method in ("rbf", "fidelity")
        experiment(0, method)
    end
    open(output, "w") do io
        println(io, "seed,method,train_n,test_n,features,qubits,layers,ridge,rbf_gamma,accuracy,elapsed_seconds,allocated_bytes")
        for seed in SEEDS, method in ("rbf", "fidelity")
            accuracy, seconds, bytes = experiment(seed, method)
            @assert 0.0 <= accuracy <= 1.0
            println(io, join((seed, method, NTRAIN, NTEST, FEATURES, QUBITS, LAYERS, RIDGE, RBF_GAMMA, accuracy, seconds, bytes), ","))
        end
    end
    println("Results: ", output)
end

main(length(ARGS) == 1 ? ARGS[1] : "kernel_benchmark_results.csv")
