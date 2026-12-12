-- Each output event represents a five-minute window for one location.
WITH Aggregates AS (
    SELECT location, System.Timestamp() AS timestamp,
        AVG(iceThickness) AS avgIceThickness,
        MIN(iceThickness) AS minIceThickness,
        MAX(iceThickness) AS maxIceThickness,
        AVG(surfaceTemperature) AS avgSurfaceTemperature,
        MIN(surfaceTemperature) AS minSurfaceTemperature,
        MAX(surfaceTemperature) AS maxSurfaceTemperature,
        MAX(snowAccumulation) AS maxSnowAccumulation,
        AVG(externalTemperature) AS avgExternalTemperature,
        COUNT(*) AS readingCount
    FROM [sensor-input] TIMESTAMP BY timestamp
    GROUP BY location, TumblingWindow(minute, 5)
), Classified AS (
    SELECT *,
        CONCAT(location, '-', CAST(timestamp AS nvarchar(max))) AS id,
        CASE
            WHEN avgIceThickness >= 30 AND avgSurfaceTemperature <= -2 THEN 'Safe'
            WHEN avgIceThickness >= 25 AND avgSurfaceTemperature <= 0 THEN 'Caution'
            ELSE 'Unsafe'
        END AS safetyStatus
    FROM Aggregates
)
SELECT * INTO [cosmos-output] FROM Classified;
SELECT * INTO [blob-output] FROM Classified;
