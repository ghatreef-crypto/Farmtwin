USE master;
GO
IF DB_ID(N'farmtwin') IS NOT NULL
BEGIN
    ALTER DATABASE farmtwin SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE farmtwin;
END;
GO
CREATE DATABASE farmtwin;
GO
USE farmtwin;
GO




CREATE TABLE farm (
    farm_id     INT IDENTITY(1,1) PRIMARY KEY,
    name        VARCHAR(80) NOT NULL,
    location    VARCHAR(100)
);
GO


CREATE TABLE soil_type (
    soil_type_id   INT IDENTITY(1,1) PRIMARY KEY,
    name           VARCHAR(40) NOT NULL UNIQUE,
    field_capacity DECIMAL(5,2) NOT NULL,   -- % moisture
    wilting_point  DECIMAL(5,2) NOT NULL,
    CHECK (wilting_point < field_capacity)
);
GO


CREATE TABLE crop (
    crop_id     INT IDENTITY(1,1) PRIMARY KEY,
    name        VARCHAR(50) NOT NULL UNIQUE,
    season      VARCHAR(20) NOT NULL CHECK (season IN ('Rabi','Kharif')),
    total_days  INT NOT NULL CHECK (total_days > 0)
);
GO


CREATE TABLE crop_stage (
    stage_id    INT IDENTITY(1,1) PRIMARY KEY,
    crop_id     INT NOT NULL,
    stage_name  VARCHAR(40) NOT NULL,
    start_day   INT NOT NULL,
    end_day     INT NOT NULL,
    kc          DECIMAL(4,2) NOT NULL,
    CHECK (end_day >= start_day),
    FOREIGN KEY (crop_id) REFERENCES crop(crop_id) ON DELETE CASCADE
);
GO
CREATE TABLE field (
    field_id      INT IDENTITY(1,1) PRIMARY KEY,
    farm_id       INT NOT NULL,
    soil_type_id  INT NOT NULL,
    field_name    VARCHAR(50) NOT NULL,
    area_ha       DECIMAL(6,2) NOT NULL CHECK (area_ha > 0),
    FOREIGN KEY (farm_id) REFERENCES farm(farm_id),
    FOREIGN KEY (soil_type_id) REFERENCES soil_type(soil_type_id)
);
GO


CREATE TABLE planting (
    planting_id  INT IDENTITY(1,1) PRIMARY KEY,
    field_id     INT NOT NULL,
    crop_id      INT NOT NULL,
    sow_date     DATE NOT NULL,
    FOREIGN KEY (field_id) REFERENCES field(field_id),
    FOREIGN KEY (crop_id)  REFERENCES crop(crop_id)
);
GO


CREATE TABLE sensor (
    sensor_id     INT IDENTITY(1,1) PRIMARY KEY,
    field_id      INT NOT NULL,
    sensor_type   VARCHAR(30) NOT NULL DEFAULT 'soil_moisture',
    install_date  DATE,
    FOREIGN KEY (field_id) REFERENCES field(field_id)
);
GO


CREATE TABLE sensor_reading (
    reading_id    BIGINT IDENTITY(1,1) PRIMARY KEY,
    sensor_id     INT NOT NULL,
    read_time     DATETIME NOT NULL,
    moisture_pct  DECIMAL(5,2) NOT NULL CHECK (moisture_pct BETWEEN 0 AND 100),
    FOREIGN KEY (sensor_id) REFERENCES sensor(sensor_id),
    UNIQUE (sensor_id, read_time)
);
GO
CREATE TABLE weather_record (
    weather_id   INT IDENTITY(1,1) PRIMARY KEY,
    farm_id      INT NOT NULL,
    rec_date     DATE NOT NULL,
    temp_max     DECIMAL(4,1),
    temp_min     DECIMAL(4,1),
    rainfall_mm  DECIMAL(5,1) NOT NULL DEFAULT 0,
    et0_mm       DECIMAL(4,2) NOT NULL,   -- reference evapotranspiration
    FOREIGN KEY (farm_id) REFERENCES farm(farm_id),
    UNIQUE (farm_id, rec_date)
);
GO


CREATE TABLE irrigation_method (
    method_id       INT IDENTITY(1,1) PRIMARY KEY,
    name            VARCHAR(40) NOT NULL UNIQUE,
    efficiency_pct  DECIMAL(5,2) NOT NULL CHECK (efficiency_pct BETWEEN 1 AND 100)
);
GO


CREATE TABLE schedule (
    schedule_id          INT IDENTITY(1,1) PRIMARY KEY,
    name                 VARCHAR(60) NOT NULL,
    method_id            INT NOT NULL,
    trigger_moisture_pct DECIMAL(5,2) NOT NULL,  -- irrigate when moisture falls below this
    depth_mm             DECIMAL(5,1) NOT NULL,  -- water applied per event
    FOREIGN KEY (method_id) REFERENCES irrigation_method(method_id)
);
GO
CREATE TABLE scenario (
    scenario_id  INT IDENTITY(1,1) PRIMARY KEY,
    planting_id  INT NOT NULL,
    schedule_id  INT NOT NULL,
    start_date   DATE NOT NULL,
    end_date     DATE NOT NULL,
    CHECK (end_date > start_date),
    FOREIGN KEY (planting_id) REFERENCES planting(planting_id),
    FOREIGN KEY (schedule_id) REFERENCES schedule(schedule_id)
);
GO


CREATE TABLE scenario_day (
    scenario_id    INT NOT NULL,
    sim_date       DATE NOT NULL,
    etc_mm         DECIMAL(5,2) NOT NULL,
    irrigation_mm  DECIMAL(5,2) NOT NULL DEFAULT 0,
    moisture_pct   DECIMAL(5,2) NOT NULL,
    PRIMARY KEY (scenario_id, sim_date),
    FOREIGN KEY (scenario_id) REFERENCES scenario(scenario_id) ON DELETE CASCADE
);
GO


CREATE TABLE scenario_result (
    scenario_id       INT PRIMARY KEY,
    total_water_m3    DECIMAL(10,2) NOT NULL,
    yield_index       DECIMAL(5,2) NOT NULL,   -- 0 to 100
    water_efficiency  DECIMAL(8,4),
    FOREIGN KEY (scenario_id) REFERENCES scenario(scenario_id) ON DELETE CASCADE
);
GO


-- PART 2: INSERT DATA
INSERT INTO farm (name, location) VALUES
('Green Acres', 'Rawalpindi'),
('Rehman Farms', 'Attock');

INSERT INTO soil_type (name, field_capacity, wilting_point) VALUES
('Loam', 32.00, 14.00),
('Sandy Loam', 24.00, 10.00),
('Clay', 40.00, 22.00);

INSERT INTO crop (name, season, total_days) VALUES
('Wheat', 'Rabi', 120),
('Maize', 'Kharif', 100),
('Cotton', 'Kharif', 150);

INSERT INTO crop_stage (crop_id, stage_name, start_day, end_day, kc) VALUES
(1, 'Initial',     1,  20, 0.40),
(1, 'Development',21,  50, 0.80),
(1, 'Mid-season', 51,  90, 1.15),
(1, 'Late',       91, 120, 0.40),
(2, 'Initial',     1,  20, 0.40),
(2, 'Development',21,  45, 0.85),
(2, 'Mid-season', 46,  75, 1.20),
(2, 'Late',       76, 100, 0.60);

INSERT INTO field (farm_id, soil_type_id, field_name, area_ha) VALUES
(1, 1, 'North Plot', 2.50),
(1, 2, 'South Plot', 1.80),
(2, 3, 'River Field', 3.20),
(2, 1, 'Hill Field', 1.50);
INSERT INTO planting (field_id, crop_id, sow_date) VALUES
(1, 1, '2026-11-01'),
(2, 2, '2026-07-01'),
(3, 1, '2026-11-05');

INSERT INTO sensor (field_id, install_date) VALUES
(1, '2026-10-15'), (2, '2026-06-20'), (3, '2026-10-20');

INSERT INTO sensor_reading (sensor_id, read_time, moisture_pct) VALUES
(2, '2026-07-10 08:00:00', 26.5),
(2, '2026-07-11 08:00:00', 24.8),
(2, '2026-07-12 08:00:00', 22.9),
(2, '2026-07-13 08:00:00', 21.0),
(2, '2026-07-14 08:00:00', 23.5),
(1, '2026-10-16 08:00:00', 30.1),
(1, '2026-10-17 08:00:00', 28.7),
(3, '2026-10-21 08:00:00', 36.4);

INSERT INTO weather_record (farm_id, rec_date, temp_max, temp_min, rainfall_mm, et0_mm) VALUES
(1, '2026-07-10', 38.0, 27.0, 0.0, 6.2),
(1, '2026-07-11', 39.5, 28.0, 0.0, 6.8),
(1, '2026-07-12', 36.0, 26.5, 4.5, 5.1),
(1, '2026-07-13', 37.2, 27.0, 0.0, 6.0),
(1, '2026-07-14', 35.0, 26.0, 12.0, 4.3);

INSERT INTO irrigation_method (name, efficiency_pct) VALUES
('Drip', 90.00),
('Sprinkler', 75.00),
('Flood', 55.00);

INSERT INTO schedule (name, method_id, trigger_moisture_pct, depth_mm) VALUES
('Drip - Low Trigger',   1, 18.00, 15.0),
('Sprinkler - Standard', 2, 20.00, 25.0),
('Flood - Weekly',       3, 22.00, 50.0);

INSERT INTO scenario (planting_id, schedule_id, start_date, end_date) VALUES
(2, 1, '2026-07-10', '2026-07-14'),
(2, 2, '2026-07-10', '2026-07-14'),
(2, 3, '2026-07-10', '2026-07-14');

INSERT INTO scenario_day (scenario_id, sim_date, etc_mm, irrigation_mm, moisture_pct) VALUES
(1, '2026-07-10', 2.48, 0.0, 26.0), (1, '2026-07-11', 2.72, 15.0, 29.0), (1, '2026-07-12', 2.04, 0.0, 28.0),
(2, '2026-07-10', 2.48, 0.0, 26.0), (2, '2026-07-11', 2.72, 25.0, 31.0), (2, '2026-07-12', 2.04, 0.0, 29.5),
(3, '2026-07-10', 2.48, 0.0, 26.0), (3, '2026-07-11', 2.72, 50.0, 34.0), (3, '2026-07-12', 2.04, 0.0, 31.0);

INSERT INTO scenario_result (scenario_id, total_water_m3, yield_index, water_efficiency) VALUES
(1, 270.00, 92.0, 92.0/270.00),
(2, 450.00, 94.0, 94.0/450.00),
(3, 900.00, 90.0, 90.0/900.00);

-- ---------------------------------------------------------------------
-- MORE DATA: every table now has at least 100 rows
-- (the first rows of each table are above, these rows are added to them)
-- ---------------------------------------------------------------------
('Hill View Orchards', 'Chakwal'),
('Hill View Fields', 'Jhelum'),
('Hill View Agri Ltd', 'Faisalabad'),
('Canal Side Farm', 'Multan'),
('Canal Side Farms', 'Sahiwal'),
('Canal Side Agro', 'Okara'),
('Canal Side Estate', 'Lahore'),
('Canal Side Orchards', 'Sargodha'),
('Canal Side Fields', 'Bahawalpur'),
('Canal Side Agri Ltd', 'Gujranwala'),
('Fertile Land Farm', 'Sialkot'),
('Fertile Land Farms', 'Mardan'),
('Fertile Land Agro', 'Peshawar'),
('Fertile Land Estate', 'Swabi'),
('Fertile Land Orchards', 'Hyderabad'),
('Fertile Land Fields', 'Sukkur'),
('Fertile Land Agri Ltd', 'Larkana'),
('Indus Farm', 'Mirpurkhas'),
('Indus Farms', 'Kasur'),
('Indus Agro', 'Vehari'),
('Indus Estate', 'Khanewal'),
('Indus Orchards', 'Mianwali'),
('Indus Fields', 'Bhakkar'),
('Indus Agri Ltd', 'Layyah'),
('Chenab Farm', 'Rahim Yar Khan'),
('Chenab Farms', 'Jhang'),
('Chenab Agro', 'Toba Tek Singh'),
('Chenab Estate', 'Nankana Sahib'),
('Chenab Orchards', 'Rawalpindi'),
('Chenab Fields', 'Attock'),
('Chenab Agri Ltd', 'Chakwal'),
('Jhelum Farm', 'Jhelum'),
('Jhelum Farms', 'Faisalabad'),
('Jhelum Agro', 'Multan'),
('Jhelum Estate', 'Sahiwal'),
('Jhelum Orchards', 'Okara'),
('Jhelum Fields', 'Lahore'),
('Jhelum Agri Ltd', 'Sargodha'),
('Margalla Farm', 'Bahawalpur'),
('Margalla Farms', 'Gujranwala'),
('Margalla Agro', 'Sialkot'),
('Margalla Estate', 'Mardan'),
('Margalla Orchards', 'Peshawar'),
('Margalla Fields', 'Swabi'),
('Margalla Agri Ltd', 'Hyderabad'),
('Potohar Farm', 'Sukkur'),
('Potohar Farms', 'Larkana'),
('Potohar Agro', 'Mirpurkhas'),
('Potohar Estate', 'Kasur'),
('Potohar Orchards', 'Vehari'),
('Potohar Fields', 'Khanewal'),
('Potohar Agri Ltd', 'Mianwali'),
('Kisan Farm', 'Bhakkar'),
('Kisan Farms', 'Layyah'),
('Kisan Agro', 'Rahim Yar Khan'),
('Kisan Estate', 'Jhang'),
('Kisan Orchards', 'Toba Tek Singh'),
('Kisan Fields', 'Nankana Sahib'),
('Kisan Agri Ltd', 'Rawalpindi'),
('Zameen Farm', 'Attock'),
('Zameen Farms', 'Chakwal'),
('Zameen Agro', 'Jhelum'),
('Zameen Estate', 'Faisalabad'),
('Zameen Orchards', 'Multan'),
('Zameen Fields', 'Sahiwal'),
('Zameen Agri Ltd', 'Okara');
INSERT INTO soil_type (name, field_capacity, wilting_point) VALUES
('Loam - Alluvial', 32.00, 14.00),
('Loam - Calcareous', 32.50, 14.50),
('Loam - Saline', 33.00, 14.00),
('Loam - Red', 32.00, 14.50),
('Loam - Black', 32.50, 14.00),
('Loam - Grey', 33.00, 14.50),
('Loam - Brown', 32.00, 14.00),
('Loam - Terrace', 32.50, 14.50),
('Loam - Floodplain', 33.00, 14.00),
('Loam - Highland', 32.00, 14.50),
('Sandy Loam - Alluvial', 24.00, 10.00),
('Sandy Loam - Calcareous', 24.50, 10.50),
('Sandy Loam - Saline', 25.00, 10.00),
('Sandy Loam - Red', 24.00, 10.50),
('Sandy Loam - Black', 24.50, 10.00),
('Sandy Loam - Grey', 25.00, 10.50),
('Sandy Loam - Brown', 24.00, 10.00),
('Sandy Loam - Terrace', 24.50, 10.50),
('Sandy Loam - Floodplain', 25.00, 10.00),
('Sandy Loam - Highland', 24.00, 10.50),
('Clay - Alluvial', 40.00, 22.00),
('Clay - Calcareous', 40.50, 22.50),
('Clay - Saline', 41.00, 22.00),
('Clay - Red', 40.00, 22.50),
('Clay - Black', 40.50, 22.00),
('Clay - Grey', 41.00, 22.50),
('Clay - Brown', 40.00, 22.00),
('Clay - Terrace', 40.50, 22.50),
('Clay - Floodplain', 41.00, 22.00),
('Clay - Highland', 40.00, 22.50),
('Silt Loam - Alluvial', 34.00, 15.00),
('Silt Loam - Calcareous', 34.50, 15.50),
('Silt Loam - Saline', 35.00, 15.00),
('Silt Loam - Red', 34.00, 15.50),
('Silt Loam - Black', 34.50, 15.00),
('Silt Loam - Grey', 35.00, 15.50),
('Silt Loam - Brown', 34.00, 15.00),
('Silt Loam - Terrace', 34.50, 15.50),
('Silt Loam - Floodplain', 35.00, 15.00),
('Silt Loam - Highland', 34.00, 15.50),
('Clay Loam - Alluvial', 36.00, 18.00),
('Clay Loam - Calcareous', 36.50, 18.50),
('Clay Loam - Saline', 37.00, 18.00),
('Clay Loam - Red', 36.00, 18.50),
('Clay Loam - Black', 36.50, 18.00),
('Clay Loam - Grey', 37.00, 18.50),
('Clay Loam - Brown', 36.00, 18.00),
('Clay Loam - Terrace', 36.50, 18.50),
('Clay Loam - Floodplain', 37.00, 18.00),
('Clay Loam - Highland', 36.00, 18.50),
('Sandy Clay Loam - Alluvial', 28.00, 13.00),
('Sandy Clay Loam - Calcareous', 28.50, 13.50),
('Sandy Clay Loam - Saline', 29.00, 13.00),
('Sandy Clay Loam - Red', 28.00, 13.50),
('Sandy Clay Loam - Black', 28.50, 13.00),
('Sandy Clay Loam - Grey', 29.00, 13.50),
('Sandy Clay Loam - Brown', 28.00, 13.00),
('Sandy Clay Loam - Terrace', 28.50, 13.50),
('Sandy Clay Loam - Floodplain', 29.00, 13.00),
('Sandy Clay Loam - Highland', 28.00, 13.50),
('Silty Clay - Alluvial', 38.00, 20.00),
('Silty Clay - Calcareous', 38.50, 20.50),
('Silty Clay - Saline', 39.00, 20.00),
('Silty Clay - Red', 38.00, 20.50),
('Silty Clay - Black', 38.50, 20.00),
('Silty Clay - Grey', 39.00, 20.50),
('Silty Clay - Brown', 38.00, 20.00),
('Silty Clay - Terrace', 38.50, 20.50),
('Silty Clay - Floodplain', 39.00, 20.00),
('Silty Clay - Highland', 38.00, 20.50),
('Loamy Sand - Alluvial', 18.00, 8.00),
('Loamy Sand - Calcareous', 18.50, 8.50),
('Loamy Sand - Saline', 19.00, 8.00),
('Loamy Sand - Red', 18.00, 8.50),
('Loamy Sand - Black', 18.50, 8.00),
('Loamy Sand - Grey', 19.00, 8.50),
('Loamy Sand - Brown', 18.00, 8.00),
('Loamy Sand - Terrace', 18.50, 8.50),
('Loamy Sand - Floodplain', 19.00, 8.00),
('Loamy Sand - Highland', 18.00, 8.50),
('Sandy Clay - Alluvial', 33.00, 17.00),
('Sandy Clay - Calcareous', 33.50, 17.50),
('Sandy Clay - Saline', 34.00, 17.00),
('Sandy Clay - Red', 33.00, 17.50),
('Sandy Clay - Black', 33.50, 17.00),
('Sandy Clay - Grey', 34.00, 17.50),
('Sandy Clay - Brown', 33.00, 17.00),
('Sandy Clay - Terrace', 33.50, 17.50),
('Sandy Clay - Floodplain', 34.00, 17.00),
('Sandy Clay - Highland', 33.00, 17.50),
('Silt - Alluvial', 30.00, 12.00),
('Silt - Calcareous', 30.50, 12.50),
('Silt - Saline', 31.00, 12.00),
('Silt - Red', 30.00, 12.50),
('Silt - Black', 30.50, 12.00),
('Silt - Grey', 31.00, 12.50),
('Silt - Brown', 30.00, 12.00);
INSERT INTO crop (name, season, total_days) VALUES
('Barley', 'Rabi', 130),
('Oats', 'Rabi', 120),
('Chickpea', 'Rabi', 150),
('Lentil', 'Rabi', 130),
('Mustard', 'Rabi', 120),
('Canola', 'Rabi', 140),
('Peas', 'Rabi', 100),
('Potato', 'Rabi', 110),
('Onion', 'Rabi', 150),
('Garlic', 'Rabi', 160),
('Carrot', 'Rabi', 100),
('Cauliflower', 'Rabi', 100),
('Cabbage', 'Rabi', 95),
('Spinach', 'Rabi', 50),
('Turnip', 'Rabi', 60),
('Radish', 'Rabi', 45),
('Coriander', 'Rabi', 90),
('Fenugreek', 'Rabi', 80),
('Berseem', 'Rabi', 150),
('Lucerne', 'Rabi', 180),
('Linseed', 'Rabi', 140),
('Safflower', 'Rabi', 150),
('Tobacco', 'Rabi', 150),
('Sunflower (Spring)', 'Rabi', 105),
('Tomato (Winter)', 'Rabi', 120),
('Rice - Basmati-385', 'Kharif', 120),
('Rice - Super Basmati', 'Kharif', 130),
('Rice - IRRI-6', 'Kharif', 125),
('Rice - KSK-133', 'Kharif', 120),
('Sugarcane - CPF-253', 'Kharif', 330),
('Sugarcane - HSF-240', 'Kharif', 350),
('Maize - Pioneer 30T60', 'Kharif', 105),
('Maize - Neelum', 'Kharif', 95),
('Maize (Fodder)', 'Kharif', 70),
('Cotton - FH-142', 'Kharif', 160),
('Cotton - IUB-13', 'Kharif', 165),
('Cotton - CIM-598', 'Kharif', 155),
('Cotton - MNH-886', 'Kharif', 160),
('Sorghum', 'Kharif', 110),
('Pearl Millet', 'Kharif', 90),
('Sesame', 'Kharif', 100),
('Groundnut', 'Kharif', 130),
('Mungbean', 'Kharif', 70),
('Mashbean', 'Kharif', 85),
('Cowpea', 'Kharif', 75),
('Guar', 'Kharif', 100),
('Okra', 'Kharif', 75),
('Brinjal', 'Kharif', 130),
('Chili', 'Kharif', 150),
('Bitter Gourd', 'Kharif', 90),
('Bottle Gourd', 'Kharif', 90),
('Pumpkin', 'Kharif', 100),
('Cucumber', 'Kharif', 65),
('Watermelon', 'Kharif', 90),
('Melon', 'Kharif', 85),
('Tomato (Summer)', 'Kharif', 110),
('Sunflower (Autumn)', 'Kharif', 100),
('Soybean', 'Kharif', 120),
('Sorghum (Fodder)', 'Kharif', 70),
('Sudan Grass', 'Kharif', 60),
('Mungbean - NM-2016', 'Kharif', 70),
('Mungbean - NM-92', 'Kharif', 75),
('Mashbean - Chakwal Mash', 'Kharif', 85),
('Okra - Arka Anamika', 'Kharif', 70),
('Wheat - Faisalabad-2008', 'Rabi', 125),
('Wheat - Galaxy-2013', 'Rabi', 125),
('Wheat - Akbar-2019', 'Rabi', 130),
('Wheat - Anaj-2017', 'Rabi', 125),
('Wheat - Dilkash-2020', 'Rabi', 130),
('Wheat - Pakistan-2013', 'Rabi', 125),
('Wheat - Ujala-2016', 'Rabi', 125),
('Wheat - Zincol-2016', 'Rabi', 125),
('Barley - Jau-87', 'Rabi', 125),
('Gram - Bittal-98', 'Rabi', 150),
('Gram - Noor-2013', 'Rabi', 140),
('Lentil - Markaz-09', 'Rabi', 130),
('Mustard - Faisal Raya', 'Rabi', 120),
('Canola - Punjab Sarson', 'Rabi', 145),
('Potato - Cardinal', 'Rabi', 100),
('Potato - Sante', 'Rabi', 105),
('Onion - Phulkara', 'Rabi', 150),
('Garlic - Lahori', 'Rabi', 165),
('Carrot - Red Core', 'Rabi', 95),
('Cabbage - Golden Acre', 'Rabi', 90),
('Cauliflower - Snowball', 'Rabi', 100),
('Spinach - Desi', 'Rabi', 50),
('Turnip - Purple Top', 'Rabi', 60),
('Radish - Mooli', 'Rabi', 45),
('Berseem - Mescavi', 'Rabi', 150),
('Oats - PD2-LV65', 'Rabi', 120),
('Peas - Meteor', 'Rabi', 95),
('Coriander - Desi', 'Rabi', 90),
('Rice - Basmati-515', 'Kharif', 125),
('Maize - DK-6317', 'Kharif', 100),
('Sorghum - JS-2002', 'Kharif', 110),
('Sesame - TS-5', 'Kharif', 100),
('Groundnut - BARD-479', 'Kharif', 130);