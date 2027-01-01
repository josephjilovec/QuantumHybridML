# Engineering audit — first repair cycle (2026-12-31)

Baseline main: 2575964bcf814e0a749bfd4bedae600c7f696fcb. Internal static review; Julia was not installed in this execution environment.

## Architecture and defect register
Flux preprocesses data, Yao circuit code encodes and transforms state vectors, then classical processing produces predictions. Variational optimization and feature-map modules are separate. CPU/GPU helpers and health/reporting are shared. These are implemented research prototypes, not validated trained models.

| Priority | Finding | Action / state |
|---|---|---|
| P0 | CuYao, Optimisers, LIBSVM and Logging dependency identifiers mismatched their upstream metadata | Correct identifiers; make archived CuYao optional via Julia extension |
| P0 | Local const in validate_qubit_count and missing Yao import in health/tests | Move constant to module scope, add imports |
| P1 | Kernel's one-sided entropy penalty breaks symmetry and self-similarity, while errors silently returned zero | Replace with normalized squared state overlap; validate inputs and cache prepared states |
| P1 | Pkg.test expects test/runtests.jl; repository had tests/ only | Add canonical runner, preserve prior suite and seed it |
| P1 | Incorrect gate constructor spelling, Float32 dispatch, full pure-state entropy rather than entanglement and training swallowed errors as infinity | Correct pair-style gate API and entropy via Schmidt values; explicit finite-difference circuit training with fixed classical layers; added analytic and finite-update tests; runtime verification pending |
| P2 | No fair repeated benchmark or runtime/memory results | Added matched kernel-ridge RBF/fidelity synthetic benchmark with fixed splits, seeds and CSV output; CI execution and broader validation pending |
| P2 | Claims of production readiness / GPU acceleration unsupported | Qualify primary README; CPU CI and GPU testing required |

## Evidence and mathematical specification
K(x,y)=abs2(dot(ψ(x)/norm(ψ(x)), ψ(y)/norm(ψ(y))). For normalized pure states it is real, symmetric and positive semidefinite with unit diagonal; matrix construction now computes states once and evaluates the same formula. Added tests for self-similarity, symmetry, Gram eigenvalues, wrong dimensions and nonfinite input. These mathematical properties do not prove the circuit encoding or training code works.

Dependency metadata: https://github.com/QuantumBFS/CuYao.jl/blob/master/Project.toml and Julia General registry, Optimisers and LIBSVM Package.toml. CuYao is archived and requires Yao 0.8; GPU extension is experimental. Initial GitHub Actions run 53085228538 stopped during Pkg.instantiate because the pre-existing Logging stdlib UUID was incorrect; updated using the official Julia v1.10 stdlib Project.toml. The local manifest is not locked; package resolution and all Julia runtime tests remain unverified. No GPU, performance, loss, accuracy or scientific comparison result is claimed yet. New matched-kernel benchmark produces a per-seed CSV with held-out accuracy, elapsed time and allocation count; CI uploads artifact after successful CPU tests.

## External review plan
Run Julia 1.10/1.11 clean Pkg.instantiate and Pkg.test; record exact resolved Manifest and CI outputs. Validate state normalization and analytic tiny circuits, numerical gradients, parameter update magnitude and errors. Run an identical synthetic dataset/split with classical linear/RBF SVM and quantum fidelity kernels, report held-out accuracy and repeated-seed variation with wall time and memory. Independently compare CPU/GPU states and reject untested GPU claims. Review limitations of exponential state size and per-sample normalization.

Proposed next release: 0.3.0-alpha.1, contingent on CPU CI. Scorecard: dependency metadata and kernel formula STATIC CORRECTED; package/CI runtime UNVERIFIED; training, baseline, GPU, reproducibility and external validation OPEN.
