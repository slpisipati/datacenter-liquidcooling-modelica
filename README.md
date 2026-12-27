# Dynamic Thermal Model of a Liquid-Cooled AI Server Rack

A transient Modelica model of a 120 kW direct-to-chip liquid-cooled GPU rack with a coolant distribution unit (CDU). I built it to study how a liquid-cooled rack responds to fast AI workload changes and to a loss of facility cooling water: how hot the GPUs get, how quickly, and what it takes to recover.

**Tools:** Modelica (OpenModelica / Dymola), LBNL Modelica Buildings Library, Modelica Standard Library 4.x

![Temperatures](plots/temperatures.png)

---

## What the model includes

| Part | How it is modeled |
|---|---|
| GPU heat | 120 kW rack; 85% captured by cold plates (102 kW to liquid), driven by a load profile |
| GPUs and cold plates | One lumped thermal mass (72 GPUs × 1 kJ/K) and a chip-to-coolant conductance (72 × 50 W/K) |
| Coolant loop | Constant-flow pump (≈2.4 kg/s for a 10 K rise), cold-plate volume (20 L), loop volume (200 L), pressure drop, expansion-tank pressure reference |
| CDU | Liquid-to-liquid heat exchanger, effectiveness 0.8 |
| Facility water | 20 °C supply; PI controller varies facility flow to hold 30 °C coolant supply |

## Test events

1. **Load step:** IT load rises from 60% to 100% at t = 600 s.
2. **Loss of facility water:** facility flow drops to near zero for 120 s at t = 1800 s, then returns.

## Results

Every result was checked against a first-principles hand calculation.

| Condition | Simulated | Hand check |
|---|---|---|
| 60% load | Supply 30 °C, return ~36 °C, GPU ~53 °C, CDU ~61 kW | ΔT = 61 kW ÷ (2.44 kg/s × 4.18 kJ/kg·K) ≈ 6 K |
| 100% load | Supply 30 °C, return 40 °C, GPU ~68 °C, CDU ~102 kW | ΔT = 10 K; GPU = 40 + 102 kW ÷ 3.6 kW/K ≈ 68 °C |
| Load step | GPU +15 K: fast rise (chip time constant ≈ 20 s), then a slower rise as the loop warms; settles in ~100 s | τ = C/G = 72 kJ/K ÷ 3.6 kW/K = 20 s |
| 2-min loss of facility water | Coolant supply +12.5 K (30 → 42.5 °C), GPU peak ~78.5 °C (+10 K), 15–20 s after cooling returns | 102 kW ÷ ~1 MJ/K ≈ 0.1 K/s → ~12 K in 120 s |
| Recovery | CDU rejects ~253 kW (~2.5× normal); facility valve fully open for ~2 min | Heat stored ≈ 102 kW × 120 s ≈ 12 MJ ≈ extra heat removed afterwards |

![CDU heat and facility flow](plots/cdu_heat_flow.png)

### What I learned

- **Ride-through is short.** With about 1 MJ/K of coolant in the loop, losing facility water raises coolant temperature about 0.1 K per second. If the hardware's coolant supply limit were 40 °C (an example), it would be crossed about 100 s after cooling is lost.
- **Recovery has a cost.** The heat stored during the outage comes back as a rebound of about 2.5× normal heat rejection, and the energy balance closes.
- **Model vs. hand calculation.** My first hand estimate put the GPUs at 63 °C using the average coolant temperature. The model gives 68 °C because the lumped cold-plate volume is fully mixed, so the GPU sees the return temperature. The model is therefore slightly conservative.

## How to run

1. Install OpenModelica (or use Dymola) with the **Modelica Buildings Library 10 or 11**.
2. Load the Buildings library, then open `RackCooling.mo`.
3. Simulate `RackCooling.LiquidCooledRack` (stop time 3600 s is preset).
4. Plot `TGPU`, `TSup`, `TRet`, `QCDU` and `mFac`.

The first ~100 s is a start-up transient from the initial conditions and is not a result.

## Limitations

- Parameter values are illustrative, chosen to be realistic, not taken from a specific product.
- The rack is lumped into one average GPU and one cold-plate volume, so it does not show flow imbalance between servers.
- Only the liquid path is modeled; the ~15% of heat that goes to room air is not.
- Facility water is a fixed-temperature source, not a chiller or dry-cooler model.

## Next steps

- Split the rack into several servers to study uneven flow
- Add pipe transport delay and a multi-segment cold plate
- Use PG25 coolant
- Replace the facility source with a chiller or dry cooler
- Couple the warm return water to a heat-pump model for waste-heat recovery
- Calibrate against measured testbed data and export as an FMU for digital-twin use

## Author

Subbalakshmi Pisipati, PhD — thermal systems engineer (HVAC-R, heat pumps, refrigeration)

## License

MIT
