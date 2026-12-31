import type { DepEdge, EntityId } from "./types";

export interface ProjectSummary {
    readonly id:             EntityId;
    readonly parent_id:      EntityId | null;
    readonly name:           string;
    readonly description_md: string;
}

export interface DagNode {
    readonly task_id: EntityId;
    readonly layer:   number;
}

export interface DepGraphPayload {
    readonly nodes: readonly DagNode[];
    readonly edges: readonly DepEdge[];
}

const TOKEN_KEY: string = "felarx_token";

export const getToken: () => string | null = (): string | null =>
    localStorage.getItem(TOKEN_KEY);
export const setToken: (token: string) => void = (token: string): void =>
    localStorage.setItem(TOKEN_KEY, token);

const headersOf: (token: string | null) => Record<string, string> = (
    token: string | null,
): Record<string, string> =>
    token
        ? {
              "Content-Type": "application/json",
              Authorization:  `Bearer ${token}`,
          }
        : { "Content-Type": "application/json" };

export const apiJson = async <T>(
    path: string,
    init?: RequestInit,
): Promise<T> => {
    const res: Response = await fetch(path, {
        ...init,
        headers: { ...headersOf(getToken()), ...(init?.headers ?? {}) },
    });
    const data: unknown = await res.json();

    if (!res.ok)
        throw new Error((data as { error?: string }).error ?? res.statusText);

    return data as T;
};

export const fetchProjects = (): Promise<readonly ProjectSummary[]> =>
    apiJson<readonly ProjectSummary[]>("/api/projects");

export const fetchDepGraph = (): Promise<DepGraphPayload> =>
    apiJson<DepGraphPayload>("/api/graph/dependencies");
