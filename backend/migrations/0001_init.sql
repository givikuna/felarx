-- 1. Universal AAAAA-00001 ID generator & cross-link registry
CREATE TABLE entity_sequences (
  prefix TEXT PRIMARY KEY CHECK (prefix ~ '^[A-Z]{5}$'),
  last_val BIGINT NOT NULL DEFAULT 0
);

CREATE TABLE entity_registry (
  id TEXT PRIMARY KEY CHECK (id ~ '^[A-Z]{5}-[0-9]{5,}$'),
  entity_type TEXT NOT NULL,
  title TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE
OR REPLACE FUNCTION next_entity_id(p_prefix TEXT) RETURNS TEXT LANGUAGE plpgsql AS $ $ DECLARE v_next BIGINT;

BEGIN
INSERT INTO
  entity_sequences (prefix, last_val)
VALUES
  (p_prefix, 1) ON CONFLICT (prefix) DO
UPDATE
SET
  last_val = entity_sequences.last_val + 1 RETURNING last_val INTO v_next;

RETURN p_prefix || '-' || lpad(v_next :: TEXT, 5, '0');

END;

$ $;

-- 2. Departments, Positions & Members
CREATE TABLE departments (
  id TEXT PRIMARY KEY DEFAULT next_entity_id('DEPRT'),
  name TEXT NOT NULL UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE members (
  id TEXT PRIMARY KEY DEFAULT next_entity_id('MEMBR'),
  username TEXT NOT NULL UNIQUE,
  email TEXT NOT NULL UNIQUE,
  full_name TEXT NOT NULL,
  department_id TEXT REFERENCES departments(id) ON DELETE
  SET
    NULL,
    -- Server-blind auth fields (SRP-6a / OPAQUE verifier + salt, never plaintext password)
    auth_salt BYTEA NOT NULL,
    auth_verifier BYTEA NOT NULL,
    auth_protocol TEXT NOT NULL DEFAULT 'srp6a-sha256',
    is_super_admin BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE member_positions (
  id BIGSERIAL PRIMARY KEY,
  member_id TEXT NOT NULL REFERENCES members(id) ON DELETE CASCADE,
  department_id TEXT REFERENCES departments(id) ON DELETE CASCADE,
  -- NULL = general position
  title TEXT NOT NULL,
  UNIQUE (member_id, department_id, title)
);

-- 3. Projects & Recursive Subprojects (subprojects inherit everything except tasks)
CREATE TABLE projects (
  id TEXT PRIMARY KEY,
  -- PROJT-00001 if parent_id IS NULL, SUBPJ-00001 if subproject
  parent_id TEXT REFERENCES projects(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  description_md TEXT NOT NULL DEFAULT '',
  created_by TEXT REFERENCES members(id) ON DELETE
  SET
    NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE project_leaders (
  project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  member_id TEXT NOT NULL REFERENCES members(id) ON DELETE CASCADE,
  PRIMARY KEY (project_id, member_id)
);

-- 4. Scoped Roles (isolated per scope_type + scope_id)
CREATE TYPE scope_kind AS ENUM ('global', 'project', 'subproject', 'team');

CREATE TABLE roles (
  id TEXT PRIMARY KEY DEFAULT next_entity_id('ROLES'),
  scope_type scope_kind NOT NULL,
  scope_id TEXT,
  -- NULL only when scope_type = 'global'
  name TEXT NOT NULL,
  permissions TEXT [] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (scope_type, scope_id, name)
);

CREATE TABLE project_members (
  project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  member_id TEXT NOT NULL REFERENCES members(id) ON DELETE CASCADE,
  role_id TEXT NOT NULL REFERENCES roles(id) ON DELETE RESTRICT,
  joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (project_id, member_id)
);

-- 5. Teams (global / project / subproject), Internal Roles & Merging
CREATE TABLE teams (
  id TEXT PRIMARY KEY DEFAULT next_entity_id('TEAMS'),
  name TEXT NOT NULL,
  scope_type scope_kind NOT NULL CHECK (
    scope_type IN ('global', 'project', 'subproject')
  ),
  scope_project_id TEXT REFERENCES projects(id) ON DELETE CASCADE,
  merged_into_team_id TEXT REFERENCES teams(id) ON DELETE
  SET
    NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (
      (
        scope_type = 'global'
        AND scope_project_id IS NULL
      )
      OR (
        scope_type IN ('project', 'subproject')
        AND scope_project_id IS NOT NULL
      )
    )
);

CREATE TABLE team_members (
  team_id TEXT NOT NULL REFERENCES teams(id) ON DELETE CASCADE,
  member_id TEXT NOT NULL REFERENCES members(id) ON DELETE CASCADE,
  internal_role_id TEXT REFERENCES roles(id) ON DELETE
  SET
    NULL,
    PRIMARY KEY (team_id, member_id)
);

CREATE TABLE team_project_assignments (
  team_id TEXT NOT NULL REFERENCES teams(id) ON DELETE CASCADE,
  project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  default_role_id TEXT NOT NULL REFERENCES roles(id) ON DELETE RESTRICT,
  PRIMARY KEY (team_id, project_id)
);

-- Maps a team's internal role to a scoped role on a target project/subproject/global
CREATE TABLE team_role_mappings (
  team_internal_role_id TEXT NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
  target_scope_type scope_kind NOT NULL CHECK (
    target_scope_type IN ('global', 'project', 'subproject')
  ),
  target_scope_id TEXT,
  granted_role_id TEXT NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
  PRIMARY KEY (
    team_internal_role_id,
    target_scope_type,
    granted_role_id
  )
);

-- 6. Tasks, Subtasks, Labels, Cross-Project Dependencies & Requests
CREATE TYPE task_priority AS ENUM (
  'critical',
  'high',
  'medium',
  'low',
  'good_to_have'
);

CREATE TYPE task_state AS ENUM (
  'unassigned',
  'assigned',
  'in_progress',
  'waiting_review',
  'under_review',
  'completed'
);

CREATE TYPE deadline_health AS ENUM ('on_track', 'approaching', 'at_risk', 'overdue');

CREATE TABLE labels (
  id BIGSERIAL PRIMARY KEY,
  project_id TEXT REFERENCES projects(id) ON DELETE CASCADE,
  -- NULL = global label
  name TEXT NOT NULL,
  color_hex TEXT NOT NULL DEFAULT '#64748b',
  UNIQUE (project_id, name)
);

CREATE TABLE tasks (
  id TEXT PRIMARY KEY DEFAULT next_entity_id('TASKS'),
  project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description_md TEXT NOT NULL DEFAULT '',
  priority task_priority NOT NULL DEFAULT 'medium',
  difficulty SMALLINT NOT NULL DEFAULT 5 CHECK (
    difficulty BETWEEN 1
    AND 10
  ),
  state task_state NOT NULL DEFAULT 'unassigned',
  starts_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deadline_at TIMESTAMPTZ,
  deadline_status deadline_health NOT NULL DEFAULT 'on_track',
  created_by TEXT REFERENCES members(id) ON DELETE
  SET
    NULL,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE task_labels (
  task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  label_id BIGINT NOT NULL REFERENCES labels(id) ON DELETE CASCADE,
  PRIMARY KEY (task_id, label_id)
);

CREATE TABLE task_assignees (
  id BIGSERIAL PRIMARY KEY,
  task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  member_id TEXT REFERENCES members(id) ON DELETE CASCADE,
  team_id TEXT REFERENCES teams(id) ON DELETE CASCADE,
  CHECK ((member_id IS NOT NULL) <> (team_id IS NOT NULL))
);

CREATE TABLE subtasks (
  id TEXT PRIMARY KEY DEFAULT next_entity_id('SUBTK'),
  task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  difficulty SMALLINT NOT NULL DEFAULT 3 CHECK (
    difficulty BETWEEN 1
    AND 10
  ),
  is_done BOOLEAN NOT NULL DEFAULT FALSE,
  completed_by TEXT REFERENCES members(id) ON DELETE
  SET
    NULL,
    completed_at TIMESTAMPTZ
);

-- Cross-project task blocking graph (cycle detection enforced on insert in OCaml)
CREATE TABLE task_dependencies (
  blocked_task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  blocker_task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  PRIMARY KEY (blocked_task_id, blocker_task_id),
  CHECK (blocked_task_id <> blocker_task_id)
);

CREATE TYPE request_kind AS ENUM ('task_addition', 'task_completion');

CREATE TYPE request_status AS ENUM ('pending', 'approved', 'rejected');

CREATE TABLE task_requests (
  id TEXT PRIMARY KEY DEFAULT next_entity_id('REQST'),
  kind request_kind NOT NULL,
  project_id TEXT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  task_id TEXT REFERENCES tasks(id) ON DELETE CASCADE,
  -- NULL for pending addition
  payload_json JSONB NOT NULL DEFAULT '{}' :: JSONB,
  requested_by TEXT NOT NULL REFERENCES members(id) ON DELETE CASCADE,
  reviewer_id TEXT REFERENCES members(id) ON DELETE
  SET
    NULL,
    status request_status NOT NULL DEFAULT 'pending',
    decision_note TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    decided_at TIMESTAMPTZ
);

-- 7. Templates, Notifications, Contributions & Audit Logs
CREATE TABLE templates (
  id TEXT PRIMARY KEY DEFAULT next_entity_id('TMPLT'),
  kind TEXT NOT NULL CHECK (kind IN ('task', 'project', 'role', 'team')),
  name TEXT NOT NULL,
  payload_json JSONB NOT NULL,
  created_by TEXT REFERENCES members(id) ON DELETE
  SET
    NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE notifications (
  id BIGSERIAL PRIMARY KEY,
  member_id TEXT NOT NULL REFERENCES members(id) ON DELETE CASCADE,
  kind TEXT NOT NULL,
  entity_id TEXT,
  message TEXT NOT NULL,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE contribution_events (
  id BIGSERIAL PRIMARY KEY,
  member_id TEXT NOT NULL REFERENCES members(id) ON DELETE CASCADE,
  project_id TEXT REFERENCES projects(id) ON DELETE
  SET
    NULL,
    entity_id TEXT,
    kind TEXT NOT NULL,
    weight SMALLINT NOT NULL DEFAULT 1,
    occurred_on DATE NOT NULL DEFAULT CURRENT_DATE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE audit_logs (
  id BIGSERIAL PRIMARY KEY,
  actor_id TEXT,
  -- MEMBR-00001 or 'root'
  action TEXT NOT NULL,
  target_id TEXT,
  metadata JSONB NOT NULL DEFAULT '{}' :: JSONB,
  ip_addr TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_tasks_project_state ON tasks (project_id, state);

CREATE INDEX idx_tasks_deadline ON tasks (deadline_at)
WHERE
  state <> 'completed';

CREATE INDEX idx_contrib_member_day ON contribution_events (member_id, occurred_on);

CREATE INDEX idx_notifications_unread ON notifications (member_id, is_read, created_at DESC);

CREATE INDEX idx_audit_created ON audit_logs (created_at DESC);
