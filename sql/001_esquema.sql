CREATE TABLE lecturas (
    ciudad          text        NOT NULL,
    hora            timestamptz NOT NULL,
    precipitacion   numeric(6,2) NOT NULL CHECK (precipitacion >= 0),
    temperatura     numeric(5,2) NOT NULL,
    humedad         numeric(5,2) NOT NULL CHECK (humedad BETWEEN 0 AND 100),
    rafaga          numeric(6,2) NOT NULL CHECK (rafaga >= 0),
    actualizado_en  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (ciudad, hora)          -- esto impide los duplicados
);

CREATE TABLE alertas (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ciudad      text         NOT NULL,
    total_mm    numeric(6,2) NOT NULL,
    umbral_mm   numeric(6,2) NOT NULL,
    enviada_en  timestamptz  NOT NULL DEFAULT now()
);
