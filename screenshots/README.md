# Screenshot evidence

All screenshots were captured during implementation and testing on December 11, 2026. The filenames identify the evidence; the notes below explain the relevant details.

| File | Evidence to look for |
|---|---|
| `00-sensor-simulator.png` | First test, messages through #102. |
| `00b-simulation-completed.png` | Completed test, message #540 and return to the terminal prompt. |
| `01-iot-hub-devices.png` | Three enabled device identities: dows-lake, fifth-avenue, nac. |
| `02-iot-hub-metrics.png` | Telemetry messages sent metric, 251 at this intermediate check. |
| `03-stream-analytics-query.png` | Aggregation SQL, one input, two outputs and sample incoming data. |
| `04-stream-analytics-running.png` | Running job, 252 input events, 18 output events and zero backlogged input events at the captured time. |
| `05-cosmos-db-data.png` | RideauCanalDB / SensorAggregations, documents and computed measurements. |
| `06-blob-storage-files.png` | historical-data container and archived newline-delimited JSON aggregates. |
| `07-dashboard-local.png` | Local dashboard, three cards and safety classifications. |
| `07b-dashboard-charts.png` | Last-hour historical charts populated for all three locations. |
| `08-dashboard-azure.png` | Azure-hosted dashboard, three cards and charts with the public host visible. |
