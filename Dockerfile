# Base image version - defined in justfile and passed via --build-arg
ARG PREFECT_BASE_IMAGE=prefecthq/prefect:3.6.10-python3.11

FROM ${PREFECT_BASE_IMAGE}

COPY requirements.txt /tmp/requirements.txt

RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r /tmp/requirements.txt && \
    rm /tmp/requirements.txt

WORKDIR /opt/prefect
