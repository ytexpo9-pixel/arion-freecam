# Ejecutar desde la raíz del proyecto:
# docker build -f tests/v9/Dockerfile -t arion-qa .
# docker run --rm arion-qa
FROM python:3.12-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends lua5.4 bash \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /arion
COPY . .
CMD ["bash", "tests/v9/run_rc5.sh"]
