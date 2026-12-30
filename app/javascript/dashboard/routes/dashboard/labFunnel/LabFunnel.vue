<script setup>
import { computed, onMounted, ref } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import LabFunnelAPI from 'dashboard/api/labFunnel';

const STAGES = [
  { key: 'autoatendimento', label: 'Autoatendimento', status: 'pending' },
  { key: 'retorno-pendente', label: 'Retorno pendente', status: 'open' },
  {
    key: 'aguardando-atendimento',
    label: 'Aguardando atendimento',
    status: 'open',
  },
  { key: 'em-atendimento', label: 'Em atendimento', status: 'open' },
  { key: 'orcamento-enviado', label: 'Orçamento enviado', status: 'snoozed' },
  { key: 'recuperacao-lead', label: 'Recuperação de lead', status: 'open' },
];

const router = useRouter();
const route = useRoute();
const { t } = useI18n();
const { showAlert } = useAlert();
const columns = ref(Object.fromEntries(STAGES.map(stage => [stage.key, []])));
const pageByStage = ref(
  Object.fromEntries(STAGES.map(stage => [stage.key, 1]))
);
const hasMore = ref(
  Object.fromEntries(STAGES.map(stage => [stage.key, false]))
);
const isLoading = ref(false);
const movingConversation = ref(null);
const draggedConversation = ref(null);

const stageColumns = computed(() =>
  STAGES.map(stage => ({ ...stage, conversations: columns.value[stage.key] }))
);

const loadStage = async (stage, page = 1, append = false) => {
  const { data } = await LabFunnelAPI.getStage({ stage: stage.key, page });
  const records = data.payload || [];
  columns.value[stage.key] = append
    ? [...columns.value[stage.key], ...records]
    : records;
  pageByStage.value[stage.key] = data.meta?.page || page;
  hasMore.value[stage.key] =
    (data.meta?.page || page) < (data.meta?.total_pages || 1);
};

const loadBoard = async () => {
  isLoading.value = true;
  try {
    await Promise.all(STAGES.map(stage => loadStage(stage)));
  } catch {
    showAlert(t('LAB_FUNNEL.LOAD_FAILED'));
  } finally {
    isLoading.value = false;
  }
};

const openConversation = conversation => {
  router.push({
    name: 'inbox_conversation',
    params: {
      accountId: route.params.accountId,
      conversation_id: conversation.id,
    },
  });
};

const onDragStart = (event, conversation, stage) => {
  draggedConversation.value = { ...conversation, sourceStage: stage.key };
  event.dataTransfer.effectAllowed = 'move';
};

const onDrop = async (stageKey, event) => {
  event.preventDefault();
  const conversation = draggedConversation.value;
  draggedConversation.value = null;
  if (!conversation || conversation.sourceStage === stageKey) return;

  movingConversation.value = conversation.id;
  try {
    await LabFunnelAPI.moveConversation({
      conversationId: conversation.id,
      stage: stageKey,
      expectedAssigneeId: conversation.assignee_id,
    });
    await loadBoard();
  } catch (error) {
    showAlert(error.response?.data?.error || t('LAB_FUNNEL.MOVE_FAILED'));
    await loadBoard();
  } finally {
    movingConversation.value = null;
  }
};

const loadMore = async stage => {
  try {
    await loadStage(stage, pageByStage.value[stage.key] + 1, true);
  } catch {
    showAlert(t('LAB_FUNNEL.LOAD_FAILED'));
  }
};

onMounted(loadBoard);
</script>

<template>
  <main class="lab-funnel flex h-full min-h-0 flex-col bg-n-background">
    <header
      class="flex items-center justify-between border-b border-n-weak px-6 py-4"
    >
      <div>
        <h1 class="text-xl font-semibold text-n-strong">
          {{ t('LAB_FUNNEL.TITLE') }}
        </h1>
        <p class="mt-1 text-sm text-n-slate-11">
          {{ t('LAB_FUNNEL.SUBTITLE') }}
        </p>
      </div>
      <button
        class="rounded-md border border-n-weak px-3 py-2 text-sm text-n-slate-12 hover:bg-n-alpha-2"
        :disabled="isLoading"
        @click="loadBoard"
      >
        {{ t('LAB_FUNNEL.REFRESH') }}
      </button>
    </header>

    <div class="flex min-h-0 flex-1 gap-4 overflow-x-auto p-4">
      <section
        v-for="stage in stageColumns"
        :key="stage.key"
        class="flex w-80 min-w-80 flex-col rounded-lg border border-n-weak bg-n-slate-2"
        @dragover.prevent
        @drop="onDrop(stage.key, $event)"
      >
        <header
          class="flex items-center justify-between border-b border-n-weak px-3 py-3"
        >
          <h2 class="text-sm font-semibold text-n-strong">{{ stage.label }}</h2>
          <span
            class="rounded-full bg-n-alpha-2 px-2 py-0.5 text-xs text-n-slate-11"
          >
            {{ stage.conversations.length }}
          </span>
        </header>
        <div class="min-h-24 flex-1 space-y-2 overflow-y-auto p-2">
          <article
            v-for="conversation in stage.conversations"
            :key="conversation.id"
            draggable="true"
            class="cursor-grab rounded-md border border-n-weak bg-n-background p-3 shadow-sm hover:border-n-slate-6"
            :class="{
              'pointer-events-none opacity-50':
                movingConversation === conversation.id,
            }"
            @dragstart="onDragStart($event, conversation, stage)"
            @click="openConversation(conversation)"
          >
            <div class="flex items-start justify-between gap-2">
              <span class="text-sm font-medium text-n-strong">{{
                conversation.contact_name
              }}</span>
              <span class="text-xs text-n-slate-10">{{ conversation.id }}</span>
            </div>
            <p class="mt-2 text-xs text-n-slate-11">
              {{ conversation.inbox_name }}
            </p>
            <p class="mt-1 text-xs text-n-slate-10">
              {{
                conversation.assignee_name ||
                conversation.team_name ||
                t('LAB_FUNNEL.UNASSIGNED')
              }}
            </p>
          </article>
          <p
            v-if="!stage.conversations.length && !isLoading"
            class="px-2 py-6 text-center text-sm text-n-slate-10"
          >
            {{ t('LAB_FUNNEL.EMPTY') }}
          </p>
          <button
            v-if="hasMore[stage.key]"
            class="w-full rounded-md px-3 py-2 text-sm text-n-slate-11 hover:bg-n-alpha-2"
            @click="loadMore(stage)"
          >
            {{ t('LAB_FUNNEL.LOAD_MORE') }}
          </button>
        </div>
      </section>
    </div>
  </main>
</template>
