-- Core tables
/*
* Table for storing users
* User row contains columns containing their id, email, role and the time the user was created.
**/
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(), -- returns a random v4 UUID - UUID is a 128-bit unique identifier.
    email TEXT UNIQUE NOT NULL,
    role TEXT NOT NULL DEFAULT 'user',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now() -- TIMESTAMPTZ converts whatever time to whatever time user is in.
);

/*
* Table for storing uploaded documents, who owns them and metadata.
* Contains the columns doc id, owner id, title, minIO key, minIO type and the time of creation.
**/
CREATE TABLE documents (
    doc_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_id UUID NOT NULL REFERENCES users(id),
    title TEXT NOT NULL,
    minio_key TEXT, -- the object key/path in MinIO
    mime_type TEXT, -- Specifies the type, could be app/pdf, text/plain
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enum that specifies the allowed job kinds.
CREATE TYPE job_type AS ENUM (
    'ingest',
    'embed',
    'summarize'
);

-- Enum over the status of a job - lifecycle state
CREATE TYPE job_status AS ENUM(
    'queued',
    'running',
    'completed',
    'failed'
);

/*
* Table for tracking jobs in the background.
* Contains the columns job id, job type, job status, requested by (who requested the job and the user id from user that requested it),
* doc id, error if needed, creation and update time.
**/
CREATE TABLE jobs (
    job_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    type job_type NOT NULL,
    status job_status NOT NULL DEFAULT 'queued',
    requested_by UUID REFERENCES users(id),
    doc_id UUID REFERENCES documents(doc_id),
    error TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now() -- An automated update implementation can be implemented in the future.
);

/*
* Stores attempts or executions of a job. Can be used for retries, metrics and auditing.
* Has the columns run id, job id (links a run to its job. if a job is deleted, its runs are automatically deleted too), started at / finishde at timing,
* model text (which model used, will be Ollama), prompt_tokens and latency ms.
**/
CREATE TABLE runs (
    run_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    job_id UUID NOT NULL REFERENCES jobs(job_id) ON DELETE CASCADE,
    started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    finished_at TIMESTAMPTZ,
    model TEXT,
    prompt_tokens INT,
    completion_tokens INT,
    latency_ms INT
);

-- Content + Embeddings
CREATE TABLE chunks (
    chunk_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    doc_id UUID NOT NULL REFERENCES documents(doc_id) ON DELETE CASCADE,
    ord INT NOT NULL,
    text TEXT NOT NULL,
    sha256 CHAR(64),
    UNIQUE (doc_id, ord)
);

CREATE TABLE embeddings (
    chunk_id UUID PRIMARY KEY REFERENCES chunks(chunk_id) ON DELETE CASCADE,
    vector VECTOR(1563) NOT NULL
);

CREATE INDEX ON chunks (doc_id, ord);
CREATE INDEX embeddings_ivfflat ON embeddings USING ivfflat (vector vecot12_l2_ops) WITH (lists = 100);