# StreamLLM
StreamLLM – Batch and streaming inference pipeline for Large Language Models (LLMs). Ingests events (tickets, messages, logs) via Event Hubs/Kafka, processes them with .NET containerized workers, enriches with LLMs (summarization, classification, PII detection), and stores results in Parquet (Data Lake) with metadata in Postgres/SQL. 
