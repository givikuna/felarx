ALTER TABLE
  member_positions DROP CONSTRAINT IF EXISTS member_positions_member_id_department_id_title_key;

ALTER TABLE
  member_positions
ADD
  CONSTRAINT uq_member_positions UNIQUE NULLS NOT DISTINCT (member_id, department_id, title);

ALTER TABLE
  roles DROP CONSTRAINT IF EXISTS roles_scope_type_scope_id_name_key;

ALTER TABLE
  roles
ADD
  CONSTRAINT uq_roles_scope_name UNIQUE NULLS NOT DISTINCT (scope_type, scope_id, name);

ALTER TABLE
  labels DROP CONSTRAINT IF EXISTS labels_project_id_name_key;

ALTER TABLE
  labels
ADD
  CONSTRAINT uq_labels_project_name UNIQUE NULLS NOT DISTINCT (project_id, name);

-- Auto-register entities in entity_registry for #AAAAA-00001 cross-linking
CREATE
OR REPLACE FUNCTION register_entity() RETURNS TRIGGER LANGUAGE plpgsql AS $ $ BEGIN
INSERT INTO
  entity_registry (id, entity_type, title)
VALUES
  (
    NEW.id,
    TG_ARGV [0],
    COALESCE(
      to_jsonb(NEW) ->> 'title',
      to_jsonb(NEW) ->> 'name',
      to_jsonb(NEW) ->> 'full_name',
      NEW.id
    )
  ) ON CONFLICT (id) DO
UPDATE
SET
  title = EXCLUDED.title;

RETURN NEW;

END;

$ $;

CREATE TRIGGER trg_reg_projects
AFTER
INSERT
  OR
UPDATE
  ON projects FOR EACH ROW EXECUTE FUNCTION register_entity('project');

CREATE TRIGGER trg_reg_tasks
AFTER
INSERT
  OR
UPDATE
  ON tasks FOR EACH ROW EXECUTE FUNCTION register_entity('task');

CREATE TRIGGER trg_reg_subtasks
AFTER
INSERT
  OR
UPDATE
  ON subtasks FOR EACH ROW EXECUTE FUNCTION register_entity('subtask');

CREATE TRIGGER trg_reg_members
AFTER
INSERT
  OR
UPDATE
  ON members FOR EACH ROW EXECUTE FUNCTION register_entity('member');

CREATE TRIGGER trg_reg_teams
AFTER
INSERT
  OR
UPDATE
  ON teams FOR EACH ROW EXECUTE FUNCTION register_entity('team');

CREATE TRIGGER trg_reg_roles
AFTER
INSERT
  OR
UPDATE
  ON roles FOR EACH ROW EXECUTE FUNCTION register_entity('role');

CREATE TRIGGER trg_reg_requests
AFTER
INSERT
  OR
UPDATE
  ON task_requests FOR EACH ROW EXECUTE FUNCTION register_entity('request');

CREATE TRIGGER trg_reg_templates
AFTER
INSERT
  OR
UPDATE
  ON templates FOR EACH ROW EXECUTE FUNCTION register_entity('template');

-- Recursive ancestor chain for subproject inheritance (everything except tasks)
CREATE
OR REPLACE FUNCTION project_ancestors(p_project_id TEXT) RETURNS TABLE(project_id TEXT, depth INT) LANGUAGE sql STABLE AS $ $ WITH RECURSIVE tree AS (
  SELECT
    id,
    parent_id,
    0 AS depth
  FROM
    projects
  WHERE
    id = p_project_id
  UNION
  ALL
  SELECT
    p.id,
    p.parent_id,
    t.depth + 1
  FROM
    projects p
    JOIN tree t ON p.id = t.parent_id
)
SELECT
  id,
  depth
FROM
  tree;

$ $;

-- Enforce team assignment scope:
-- global team -> any project; project/subproject team -> its scope project or any descendant subproject
CREATE
OR REPLACE FUNCTION check_team_assignment_scope() RETURNS TRIGGER LANGUAGE plpgsql AS $ $ DECLARE v_scope scope_kind;

v_scope_project TEXT;

v_allowed BOOLEAN;

BEGIN
SELECT
  scope_type,
  scope_project_id INTO v_scope,
  v_scope_project
FROM
  teams
WHERE
  id = NEW.team_id;

IF v_scope = 'global' THEN RETURN NEW;

END IF;

SELECT
  EXISTS (
    SELECT
      1
    FROM
      project_ancestors(NEW.project_id)
    WHERE
      project_id = v_scope_project
  ) INTO v_allowed;

IF NOT v_allowed THEN RAISE EXCEPTION 'Team % (scope %) cannot be assigned outside %',
NEW.team_id,
v_scope,
v_scope_project;

END IF;

RETURN NEW;

END;

$ $;

CREATE TRIGGER trg_team_assignment_scope BEFORE
INSERT
  OR
UPDATE
  ON team_project_assignments FOR EACH ROW EXECUTE FUNCTION check_team_assignment_scope();

-- SRP-6a ephemeral login handshakes & active sessions
CREATE TABLE srp_challenges (
  challenge_id TEXT PRIMARY KEY,
  member_id TEXT NOT NULL REFERENCES members(id) ON DELETE CASCADE,
  server_secret_b BYTEA NOT NULL,
  server_public_b BYTEA NOT NULL,
  client_public_a BYTEA NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE sessions (
  token_hash TEXT PRIMARY KEY,
  actor_id TEXT NOT NULL,
  -- 'root' or MEMBR-00001
  is_root BOOLEAN NOT NULL DEFAULT FALSE,
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
