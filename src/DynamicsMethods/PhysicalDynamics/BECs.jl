# BECs.jl

using Statistics: mean

# ============================================================
# 1. Equations of motion for the coupled condensates
# ============================================================

"""
BECs!(du, u, p, t)

Write the derivatives of the state u = [S_a, θ_a, S_b, θ_b] into du at time t.
The parameter vector p = [u_ab, u_a] sets u_b = u_a. Both tunneling amplitudes are 1.

For each component i with partner j, the equations are

    dS_i/dt = v_i * sqrt(1 - S_i²) * sin(θ_i)
    dθ_i/dt = -u_i*S_i - v_i*S_i*cos(θ_i)/sqrt(1 - S_i²) - u_ab*S_j
"""
function BECs!(du, u, p, t)
    S_a, θ_a, S_b, θ_b = u
    u_ab = p[1]

    u_a = p[2]
    u_b = p[2]
    v_a = 1.0
    v_b = 1.0

    # Evaluate the four derivatives.

    du[1] = v_a * sqrt(1 - S_a^2) * sin(θ_a)
    du[2] = -u_a * S_a - (v_a * S_a) / sqrt(1 - S_a^2) * cos(θ_a) - u_ab * S_b
    du[3] = v_b * sqrt(1 - S_b^2) * sin(θ_b)
    du[4] = -u_b * S_b - (v_b * S_b) / sqrt(1 - S_b^2) * cos(θ_b) - u_ab * S_a
end

# ============================================================
# 2. Mean component energies
# ============================================================

"""
calculate_BECs_energy(matrix; u_a=1.2, u_b=u_a, v_a=1.0, v_b=1.0)

Return the mean bare energies (E_a, E_b) over all columns of the trajectory.
Rows must follow [S_a, θ_a, S_b, θ_b]. Use the same interaction strengths and
tunneling amplitudes as in the simulation. The coupling energy is excluded.

    E_i = mean(-(u_i/2)*S_i² + v_i*sqrt(1-S_i²)*cos(θ_i))
"""
function calculate_BECs_energy(
    matrix;
    u_a = 1.2,
    u_b = u_a,
    v_a = 1.0,
    v_b = 1.0,
)
    S_a = @view matrix[1, :]
    θ_a = @view matrix[2, :]
    S_b = @view matrix[3, :]
    θ_b = @view matrix[4, :]

    # Average the energy of component a.
    E_a = mean(
        -(u_a / 2) * S_a .^ 2 +
        v_a * sqrt.(1 .- S_a .^ 2) .* cos.(θ_a)
    )

    # Average the energy of component b.
    E_b = mean(
        -(u_b / 2) * S_b .^ 2 +
        v_b * sqrt.(1 .- S_b .^ 2) .* cos.(θ_b)
    )

    return E_a, E_b
end
