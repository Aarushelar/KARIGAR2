-- Database Schema for Site Manager (PostgreSQL)
-- Micro and Small Construction Management Platform

CREATE TABLE IF NOT EXISTS users (
    id VARCHAR(64) PRIMARY KEY,
    phone VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    role VARCHAR(20) NOT NULL CHECK (role IN ('supervisor', 'contractor', 'client')),
    language VARCHAR(20) DEFAULT 'hinglish',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS sites (
    id VARCHAR(64) PRIMARY KEY,
    contractor_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(150) NOT NULL,
    type VARCHAR(50) NOT NULL CHECK (type IN ('residential', 'commercial', 'renovation')),
    address TEXT NOT NULL,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    geofence_radius INTEGER DEFAULT 150,
    budget NUMERIC(15, 2) NOT NULL DEFAULT 0.0,
    start_date DATE NOT NULL,
    target_date DATE NOT NULL,
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'completed', 'on_hold')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS site_supervisors (
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    supervisor_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    assigned_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (site_id, supervisor_id)
);

CREATE TABLE IF NOT EXISTS labour_attendance (
    id VARCHAR(64) PRIMARY KEY,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    trade VARCHAR(50) NOT NULL CHECK (trade IN ('mistri', 'helper', 'mason', 'carpenter', 'electrician', 'plumber', 'painter', 'welder')),
    count INTEGER NOT NULL CHECK (count >= 0),
    wage_rate NUMERIC(10, 2) DEFAULT 0.0,
    supervisor_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    synced BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS materials (
    id VARCHAR(64) PRIMARY KEY,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    item VARCHAR(50) NOT NULL CHECK (item IN ('cement', 'sand', 'steel', 'bricks', 'aggregate', 'tiles', 'paint', 'pipes', 'wires', 'other')),
    quantity NUMERIC(10, 2) NOT NULL CHECK (quantity >= 0),
    unit VARCHAR(20) NOT NULL CHECK (unit IN ('bag', 'truck', 'kg', 'piece', 'meter', 'brass', 'ton')),
    action VARCHAR(20) NOT NULL CHECK (action IN ('received', 'used', 'ordered')),
    cost NUMERIC(12, 2) DEFAULT 0.0,
    supplier VARCHAR(150),
    supervisor_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    synced BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS expenses (
    id VARCHAR(64) PRIMARY KEY,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    category VARCHAR(50) NOT NULL CHECK (category IN ('labour', 'material', 'transport', 'equipment', 'misc')),
    payee VARCHAR(150) NOT NULL,
    amount NUMERIC(12, 2) NOT NULL CHECK (amount >= 0),
    description TEXT,
    supervisor_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    synced BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS subcontractors (
    id VARCHAR(64) PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    trade VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    contract_amount NUMERIC(15, 2) NOT NULL DEFAULT 0.0,
    paid_amount NUMERIC(15, 2) DEFAULT 0.0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS subcontractor_tasks (
    id VARCHAR(64) PRIMARY KEY,
    subcontractor_id VARCHAR(64) NOT NULL REFERENCES subcontractors(id) ON DELETE CASCADE,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    task_description TEXT NOT NULL,
    status VARCHAR(30) DEFAULT 'started' CHECK (status IN ('started', 'in_progress', 'completed')),
    supervisor_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    synced BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS progress_updates (
    id VARCHAR(64) PRIMARY KEY,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    milestone VARCHAR(50) NOT NULL CHECK (milestone IN ('slab', 'column', 'foundation', 'brickwork', 'plastering', 'flooring', 'painting', 'other')),
    description TEXT NOT NULL,
    photo_url TEXT,
    percentage INTEGER NOT NULL CHECK (percentage >= 0 AND percentage <= 100),
    supervisor_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    synced BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS drawings (
    id VARCHAR(64) PRIMARY KEY,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    name VARCHAR(150) NOT NULL,
    version VARCHAR(20) NOT NULL DEFAULT 'v1',
    file_url TEXT NOT NULL,
    uploaded_by VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS customer_requirements (
    id VARCHAR(64) PRIMARY KEY,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    client_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    requirement TEXT NOT NULL,
    budget NUMERIC(15, 2) DEFAULT 0.0,
    deadline DATE,
    status VARCHAR(30) DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'in_progress', 'completed')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS payments (
    id VARCHAR(64) PRIMARY KEY,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    type VARCHAR(30) NOT NULL CHECK (type IN ('received', 'paid')),
    party VARCHAR(150) NOT NULL,
    amount NUMERIC(15, 2) NOT NULL CHECK (amount >= 0),
    date DATE NOT NULL,
    description TEXT,
    supervisor_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    synced BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS alerts (
    id VARCHAR(64) PRIMARY KEY,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    type VARCHAR(50) NOT NULL,
    message TEXT NOT NULL,
    severity VARCHAR(20) DEFAULT 'medium' CHECK (severity IN ('low', 'medium', 'high', 'critical')),
    is_read BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS chat_messages (
    id VARCHAR(64) PRIMARY KEY,
    site_id VARCHAR(64) NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    sender_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    message_type VARCHAR(30) DEFAULT 'text' CHECK (message_type IN ('text', 'audio', 'photo', 'drawing', 'system')),
    content TEXT NOT NULL,
    media_url TEXT,
    ai_processed BOOLEAN DEFAULT false,
    synced BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS sync_queue (
    id VARCHAR(64) PRIMARY KEY,
    action_type VARCHAR(50) NOT NULL,
    payload JSONB NOT NULL,
    synced BOOLEAN DEFAULT false,
    retry_count INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Indices for rapid querying
CREATE INDEX IF NOT EXISTS idx_sites_contractor ON sites(contractor_id);
CREATE INDEX IF NOT EXISTS idx_site_supervisors_sup ON site_supervisors(supervisor_id);
CREATE INDEX IF NOT EXISTS idx_labour_site_date ON labour_attendance(site_id, date);
CREATE INDEX IF NOT EXISTS idx_materials_site_date ON materials(site_id, date);
CREATE INDEX IF NOT EXISTS idx_expenses_site_date ON expenses(site_id, date);
CREATE INDEX IF NOT EXISTS idx_progress_site ON progress_updates(site_id);
CREATE INDEX IF NOT EXISTS idx_chat_site_created ON chat_messages(site_id, created_at);
CREATE INDEX IF NOT EXISTS idx_sync_queue_synced ON sync_queue(synced);
