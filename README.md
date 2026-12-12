# Real-time Monitoring System for Rideau Canal Skateway

**Course:** CST8916 – Remote Data and Real-time Applications (Fall 2026)  
**Student:** Samuel Vachon  
**Student ID:** 041101891

## Scenario and objectives

The National Capital Commission needs timely visibility into conditions at three locations on the Rideau Canal Skateway. This educational prototype simulates environmental readings, aggregates them in Azure, stores and archives the results, and presents safety classifications and recent trends. It is not a real-world ice safety assessment.

## System architecture

![Rideau Canal monitoring architecture](architecture/architecture-diagram.png)

Three Python IoT device clients send JSON readings every ten seconds to Azure IoT Hub. Azure Stream Analytics consumes telemetry using event timestamps, groups records by location into non-overlapping five-minute windows, calculates statistics and assigns a safety status. It sends the same aggregate to Cosmos DB for dashboard access and Blob Storage for historical archiving. The Express server uses Cosmos DB's read-only key and returns recent records to the browser. The dashboard polls every 30 seconds; new aggregates arrive at five-minute window boundaries, not every poll.

## Implementation

| Component | Configuration |
|---|---|
| [Sensor simulator](https://github.com/SamVachon/rideau-canal-sensor-simulation) | Python, Azure IoT Device SDK; three independent device identities |
| IoT Hub | `rideau-canal-iot-sv`, F1; `dows-lake`, `fifth-avenue`, `nac` |
| Stream Analytics | `rideau-canal-analytics`, Standard V2; `sensor-input`, `cosmos-output`, `blob-output`; compatibility 1.2 |
| Cosmos DB | `rideau-canal-cosmos-sv`, `RideauCanalDB` / `SensorAggregations`, partition `/location`, document ID location + window timestamp |
| Blob Storage | `rideaucanalstoragesv`, `historical-data`, `aggregations/{date}/{time}`, newline-delimited JSON |
| [Web dashboard](https://github.com/SamVachon/rideau-canal-dashboard) | Express, Azure Cosmos SDK, Chart.js, local or Azure App Service |

The complete [Stream Analytics query](stream-analytics/query.sql) computes average/minimum/maximum ice thickness and surface temperature, maximum snow accumulation, average outside temperature and reading count. The same result is sent to both outputs. Safety classification uses average ice thickness and surface temperature.

| Status | Rule (evaluated in order) |
|---|---|
| Safe | Ice ≥ 30 cm and surface temperature ≤ −2°C |
| Caution | Ice ≥ 25 cm and surface temperature ≤ 0°C |
| Unsafe | All other conditions |

The dashboard was deployed on a Linux F1 App Service plan in West US 3 after the Canada Central F1 quota restriction. The other core resources were created in Canada Central.

## Repository and demo links

- [Main documentation repository](https://github.com/SamVachon/CST8916-Final-Project)
- [Sensor simulation repository](https://github.com/SamVachon/rideau-canal-sensor-simulation)
- [Web dashboard repository](https://github.com/SamVachon/rideau-canal-dashboard)
- Live dashboard: [Azure-hosted dashboard](https://rideau-canal-dashboard-sv.azurewebsites.net) (verified during testing; may be unavailable after lab resource cleanup)
- Video demonstration: [YouTube demonstration](https://www.youtube.com/watch?v=QYZiMd9xhdE)
- [All repository links](LINKS.md)

## Setup instructions

Prerequisites: Azure subscription permitting IoT Hub, Stream Analytics, Cosmos DB, Storage and optionally App Service; Azure CLI and azure-iot extension; Python 3, Node.js 22+, npm, jq and Bash. Create the resource group `RideauCanalRG` in an allowed region, the services in the configuration table, the Cosmos database/container and the blob container. Register the three device IDs. The scripts in `scripts/` expect the existing resource names above and the three repositories as sibling folders.

1. Run `bash scripts/configure-pipeline.sh` from the documentation repo. It configures the input, outputs, query and private `.env` files in the sibling repositories. Review the configuration in the Azure portal.
2. Run `bash scripts/start-pipeline.sh` when ready to collect data.
3. Run `bash scripts/run-simulator.sh` for a 30-minute simulation.
4. Start the dashboard following its repository README; verify actual Cosmos records, historical charts and refresh behavior.
5. If allowed, run `bash scripts/try-app-service.sh westus3` to attempt free F1 deployment. Do not switch to a paid plan without budget approval.
6. Capture screenshots and record a narrated demonstration. Stop Stream Analytics and remove project resources after verification and submission as appropriate.

## Results and analysis

The completed 30-minute simulation sent 540 messages (180 per location), matching the expected rate of three messages every ten seconds. An earlier test sent 102 messages before being stopped manually; it is separate from the completed run.

The deployed dashboard showed the following observed results for the five-minute window ending December 11, 2026 at 6:15 PM EST (23:15 UTC):

| Location | Avg. ice thickness | Avg. surface temperature | Max. snow | Avg. external temperature | Reading count | Safety status |
|---|---:|---:|---:|---:|---:|---|
| Dow's Lake | 33.9 cm | -4.9°C | 2.3 cm | -7.9°C | 30 | Safe |
| Fifth Avenue | 28.2 cm | -1.0°C | 3.4 cm | -3.8°C | 30 | Caution |
| NAC | 22.0 cm | 1.1°C | 5.0 cm | -0.9°C | 30 | Unsafe |

Dow's Lake met both Safe thresholds. Fifth Avenue met the Caution thresholds but not the Safe thresholds. NAC failed the Caution thresholds. The overall status was Unsafe because at least one location was Unsafe. All three locations had 30 readings per full window, consistent with the intended sampling frequency.

During an intermediate monitoring check, IoT Hub reported 251 telemetry messages and Stream Analytics reported 252 input events, 18 output events and zero backlogged input events. These are snapshots taken at different times, not final totals or a delivery-loss calculation. The Cosmos DB Data Explorer showed aggregated documents for all three locations, and Blob Storage contained newline-delimited JSON aggregates. The local and deployed dashboards both displayed populated historical charts. A later dashboard screenshot showed the window advancing from 6:05 PM to 6:10 PM, demonstrating that new aggregates became available. The browser is configured to poll every 30 seconds, but new measurements are displayed at five-minute window boundaries. End-to-end latency was not independently benchmarked.

These results show that the pipeline kept up with the small simulated workload during the observed test. In a production system, real sensors, calibration, more extensive reliability tests, security controls and validated safety criteria would be necessary. These simulated classifications must not be used for actual skating decisions.

### Screenshots

The following screenshots document the implementation and observed results:

| Evidence | File |
|---|---|
| Simulator running | [00-sensor-simulator.png](screenshots/00-sensor-simulator.png) |
| Completed 540-message test | [00b-simulation-completed.png](screenshots/00b-simulation-completed.png) |
| Three registered devices | [01-iot-hub-devices.png](screenshots/01-iot-hub-devices.png) |
| Messages received | [02-iot-hub-metrics.png](screenshots/02-iot-hub-metrics.png) |
| Stream Analytics query | [03-stream-analytics-query.png](screenshots/03-stream-analytics-query.png) |
| Job running | [04-stream-analytics-running.png](screenshots/04-stream-analytics-running.png) |
| Cosmos DB documents | [05-cosmos-db-data.png](screenshots/05-cosmos-db-data.png) |
| Archived files | [06-blob-storage-files.png](screenshots/06-blob-storage-files.png) |
| Local dashboard with real data | [07-dashboard-local.png](screenshots/07-dashboard-local.png) |
| Historical charts | [07b-dashboard-charts.png](screenshots/07b-dashboard-charts.png) |
| Azure-hosted dashboard | [08-dashboard-azure.png](screenshots/08-dashboard-azure.png) |

## Challenges and solutions

- **App Service quota:** The Canada Central F1 plan failed because the subscription had a limit of zero instances in that region. A free F1 Linux plan in West US 3 was created instead. The deployment completed with runtime status `RuntimeSuccessful`, and the live website displayed the Cosmos DB data and charts.
- **Azure CLI:** The initial IoT Hub policy command used an unrecognized `--policy-name` argument. The command was corrected to use `--hub-name` and `--name service`, and the pipeline configuration was rerun successfully.
- **Windows Node.js:** The local terminal initially could not run npm. Node.js setup and using `npm.cmd` in PowerShell allowed the dependencies and local server to run. The local dashboard was restarted when localhost refused the connection.
- **Cost management:** After the 30-minute test, the Stream Analytics job was stopped and its `Stopped` state was verified. The database and storage were retained for the demonstration. Cloud resources should be removed after the final checks to avoid unnecessary costs.

## AI tools disclosure

- **Tool:** ChatGPT.
- **Purpose:** Code generation, troubleshooting, infrastructure automation, architecture diagram, documentation and video outline.
- **Extent:** ChatGPT generated the initial Python simulator, Stream Analytics SQL, Node.js/Express backend, dashboard frontend, Bash scripts, architecture diagram and README drafts. I created the GitHub repositories, executed the Azure provisioning and configuration commands, applied the CLI correction in Cloud Shell, deployed the application, resolved local npm/startup issues, ran the simulation, verified the Azure outputs, captured screenshots, and recorded the demonstration. The results reported here come from my actual testing, not fabricated sample output. I used AI assistance to summarize those results and document the implementation.

## References

- [Azure IoT Device SDK for Python](https://github.com/Azure/azure-iot-sdk-python)
- [Azure Stream Analytics query language](https://learn.microsoft.com/stream-analytics-query/stream-analytics-query-language-reference)
- [Azure Stream Analytics Cosmos DB output](https://learn.microsoft.com/azure/stream-analytics/azure-cosmos-db-output)
- [Azure Stream Analytics Blob Storage output](https://learn.microsoft.com/azure/stream-analytics/blob-storage-azure-data-lake-gen2-output)
- [Azure Cosmos DB JavaScript SDK](https://learn.microsoft.com/javascript/api/overview/azure/cosmos-readme)
- [Express](https://expressjs.com/) and [Chart.js](https://www.chartjs.org/docs/latest/)
