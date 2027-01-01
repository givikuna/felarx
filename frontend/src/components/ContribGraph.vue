<script setup lang="ts">
import { computed, type ComputedRef } from "vue";
import * as R from "ramda";
import type { ContributionDay } from "../lib/types";

interface Props {
    readonly days: readonly ContributionDay[];
}

const props: Props = defineProps<Props>();
const levelOf: (count: number) => number = (count: number): number =>
    count <= 0 ? 0
    : count <= 2 ? 1
    : count <= 5 ? 2
    : count <= 9 ? 3
    : 4;

const weeks: ComputedRef<readonly (readonly ContributionDay[])[]> = computed(
    (): readonly (readonly ContributionDay[])[] =>
        R.splitEvery(7, [...props.days]),
);
</script>

<template>
    <section
        class="contrib-graph"
        aria-label="Member contributions"
    >
        <div
            v-for="(week, wi) in weeks"
            :key="wi"
            class="contrib-col"
        >
            <span
                v-for="day in week"
                :key="day.date"
                class="contrib-cell"
                :data-level="levelOf(day.count)"
                :title="`${day.date}: ${day.count} contributions`"
            />
        </div>
    </section>
</template>
