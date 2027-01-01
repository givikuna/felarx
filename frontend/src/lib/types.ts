export type EntityPrefix =
    | "MEMBR"
    | "DEPRT"
    | "PROJT"
    | "SUBPJ"
    | "TASKS"
    | "SUBTK"
    | "TEAMS"
    | "ROLES"
    | "REQST"
    | "TMPLT";

export type EntityId = `${EntityPrefix}-${string}`;

export type TaskPriority =
    "critical" | "high" | "medium" | "low" | "good_to_have";

export type TaskState =
    | "unassigned"
    | "assigned"
    | "in_progress"
    | "waiting_review"
    | "under_review"
    | "completed";

export type DeadlineHealth = "on_track" | "approaching" | "at_risk" | "overdue";

export interface Subtask {
    readonly id:         EntityId;
    readonly title:      string;
    readonly difficulty: number;
    readonly isDone:     boolean;
}

export interface Task {
    readonly id:             EntityId;
    readonly projectId:      EntityId;
    readonly title:          string;
    readonly descriptionMd:  string;
    readonly priority:       TaskPriority;
    readonly difficulty:     number;
    readonly state:          TaskState;
    readonly startsAt:       string;
    readonly deadlineAt:     string | null;
    readonly deadlineStatus: DeadlineHealth;
    readonly subtasks:       readonly Subtask[];
}

export interface DepEdge {
    readonly blocked: EntityId;
    readonly blocker: EntityId;
}

export interface ContributionDay {
    readonly date:  string;
    readonly count: number;
}
