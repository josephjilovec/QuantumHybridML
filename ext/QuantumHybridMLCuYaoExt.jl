module QuantumHybridMLCuYaoExt
using QuantumHybridML
using CuYao
using Yao

function cuda_available()
    try
        CuYao.cu(zero_state(1))
        return true
    catch
        return false
    end
end

function cuda_apply(f, reg)
    result = f(CuYao.cu(reg))
    return ArrayReg(Array(result.state))
end
end
