<script setup lang="ts">
import { computed, type ComputedRef } from "vue";
import * as R from "ramda";
import type { DepEdge, EntityId } from "../lib/types";
import type { DagNode } from "../lib/api";

interface PositionedNode {
    readonly id: EntityId;
    readonly x:  number;
    readonly y:  number;
}
interface Props {
    readonly nodes: readonly DagNode[];
    readonly edges: readonly DepEdge[];
}

const props: Props = defineProps<Props>();

const COL_W: number = 190;
const ROW_H: number = 64;
const NODE_W: number = 136;
const NODE_H: number = 34;

const positioned: ComputedRef<readonly PositionedNode[]> = computed(
    (): readonly PositionedNode[] => {
        const grouped: Partial<Record<string, DagNode[]>> = R.groupBy(
            (n: DagNode): string => String(n.layer),
            [...props.nodes],
        );
        return R.chain(
            ([layerStr, group]: [
                string,
                DagNode[] | undefined,
            ]): PositionedNode[] =>
                (group ?? []).map(
                    (n: DagNode, rowIdx: number): PositionedNode => ({
                        id: n.task_id,
                        x:  24 + Number(layerStr) * COL_W,
                        y:  24 + rowIdx * ROW_H,
                    }),
                ),
            Object.entries(grouped),
        );
    },
);

const byId: ComputedRef<Readonly<Record<string, PositionedNode>>> = computed(
    (): Readonly<Record<string, PositionedNode>> =>
        R.indexBy((n: PositionedNode): string => n.id, [...positioned.value]),
);

const width: ComputedRef<number> = computed((): number =>
    Math.max(
        420,
        ...positioned.value.map(
            (n: PositionedNode): number => n.x + NODE_W + 40,
        ),
    ),
);

const height: ComputedRef<number> = computed((): number =>
    Math.max(
        160,
        ...positioned.value.map(
            (n: PositionedNode): number => n.y + NODE_H + 40,
        ),
    ),
);
</script>

<template>
    <svg
        class="dep-graph"
        :viewBox="`0 0 ${width} ${height}`"
        role="img"
        aria-label="Dependency graph"
    >
        <defs>
            <marker
                id="arrow"
                markerWidth="8"
                markerHeight="8"
                refX="7"
                refY="4"
                orient="auto"
            >
                <path
                    d="M0,0 L8,4 L0,8 Z"
                    fill="var(--accent)"
                />
            </marker>
        </defs>

        <line
            v-for="e in edges"
            :key="`${e.blocker}->${e.blocked}`"
            :x1="(byId[e.blocker]?.x ?? 0) + NODE_W"
            :y1="(byId[e.blocker]?.y ?? 0) + NODE_H / 2"
            :x2="byId[e.blocked]?.x ?? 0"
            :y2="(byId[e.blocked]?.y ?? 0) + NODE_H / 2"
            stroke="var(--accent)"
            stroke-width="1.5"
            marker-end="url(#arrow)"
        />

        <g
            v-for="n in positioned"
            :key="n.id"
            :transform="`translate(${n.x},${n.y})`"
        >
            <rect
                :width="NODE_W"
                :height="NODE_H"
                rx="6"
                fill="var(--surface)"
                stroke="var(--border)"
            />
            <text
                :x="NODE_W / 2"
                :y="NODE_H / 2 + 4"
                text-anchor="middle"
                fill="var(--text)"
                font-size="12"
            >
                {{ n.id }}
            </text>
        </g>
    </svg>
</template>
