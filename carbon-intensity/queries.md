
# Energy and Carbon Queries

All queries are intended for VictoriaMetrics VMUI.

## Host CPU power (W)

```promql
macos_cpu_power_watts
```

## Host CPU energy over five minutes (J)

```promql
increase(macos_cpu_energy_joules_total[5m])
```

## Host CPU energy over five minutes (kWh)

```promql
increase(macos_cpu_energy_joules_total[5m]) / 3600000
```

## Carbon intensity scenarios (gCO2e/kWh)

```promql
carbon_intensity_gco2e_per_kwh{source="synthetic"}
```

## Estimated host CPU operational carbon emissions (gCO2e)

Rolling five-minute measurement window:

```promql
carbon_intensity_gco2e_per_kwh{source="synthetic"}
*
scalar(
  increase(
    macos_cpu_energy_joules_total{
      source="powermetrics",
      scope="host",
      host="apple-m4"
    }[5m]
  ) / 3600000
)
```

## Estimated host CPU carbon emission rate (gCO2e/h)

```promql
carbon_intensity_gco2e_per_kwh{source="synthetic"}
*
scalar(
  macos_cpu_power_watts{
    source="powermetrics",
    scope="host",
    host="apple-m4"
  } / 1000
)
```

## Measurement boundaries

- Carbon intensity scenarios are synthetic.
- Energy estimates represent the physical host CPU.
- Host CPU energy cannot be directly attributed to the Java application.
- Kepler's synthetic energy metrics are excluded from carbon calculations.
- These calculations estimate operational emissions, not a complete Software Carbon Intensity (SCI) score.
- Continuous power collection is required for complete measurement windows.

