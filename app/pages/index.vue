<script setup lang="ts">
interface MemberListItem {
  id: number
  number: number
  displayNumber: string
  name: string
  section: string
  missingContact: boolean
  deleted: boolean
}

const SECTIONS = [
  'Infant Jesus (6–11)',
  'Young Apostles (12–17)',
  'Christian Soldiers (18+)'
]

const ACTIVITIES = [
  'Choir',
  'Dancing',
  'Quiz',
  'Altar Serving',
  'Bible Study',
  'Marching / Drill',
  'Drama',
  'Sports',
  'Visits to the Sick & Charity',
  'Other'
]

const auth = useAuthStore()

// E01-REQ-06 / E01-REQ-07 — server-side search and filters. Selects refetch
// on change; the search box applies on Enter (or its Search button).
const filters = reactive({ q: '', section: '', activity: '', status: 'active' })
const qInput = ref('')

function applyQuery() {
  filters.q = qInput.value.trim()
}

function clearFilters() {
  qInput.value = ''
  filters.q = ''
  filters.section = ''
  filters.activity = ''
  filters.status = 'active'
}

const hasFilters = computed(
  () => filters.q !== '' || filters.section !== '' || filters.activity !== '' || filters.status !== 'active'
)

const { data: members, status } = await useFetch<MemberListItem[]>('/api/members', {
  query: computed(() => ({
    q: filters.q || undefined,
    section: filters.section || undefined,
    activity: filters.activity || undefined,
    status: filters.status !== 'active' ? filters.status : undefined
  })),
  watch: [filters]
})

async function signOut() {
  await auth.signOut()
  await navigateTo('/login')
}
</script>

<template>
  <div>
    <header class="app-header">
      <div class="header-inner">
        <div>
          <h1>CYO Membership</h1>
          <p class="subtitle">St. John the Baptist Parish — Catholic Youth Organization, Akwaley, Kasoa</p>
        </div>
        <div class="header-user">
          <span>{{ auth.user?.name }}</span>
          <button class="btn btn-ghost" type="button" @click="signOut">Sign out</button>
        </div>
      </div>
    </header>

    <main class="container">
      <div class="list-head">
        <h2>Members</h2>
        <NuxtLink class="btn btn-primary" to="/members/new">New member</NuxtLink>
      </div>

      <!-- E01-REQ-06 / E01-REQ-07 — search + filters toolbar -->
      <form class="toolbar card" role="search" @submit.prevent="applyQuery">
        <div class="field">
          <label for="f-q">Search</label>
          <input
            id="f-q"
            v-model="qInput"
            type="search"
            placeholder="Part of a name, or phone digits"
            @keyup.enter="applyQuery"
          />
        </div>
        <div class="field">
          <label for="f-section">Section</label>
          <select id="f-section" v-model="filters.section">
            <option value="">All sections</option>
            <option v-for="s in SECTIONS" :key="s" :value="s">{{ s }}</option>
          </select>
        </div>
        <div class="field">
          <label for="f-activity">Activity</label>
          <select id="f-activity" v-model="filters.activity">
            <option value="">All activities</option>
            <option v-for="a in ACTIVITIES" :key="a" :value="a">{{ a }}</option>
          </select>
        </div>
        <div class="field">
          <label for="f-status">Status</label>
          <select id="f-status" v-model="filters.status">
            <option value="active">Active</option>
            <option value="deleted">Deleted</option>
          </select>
        </div>
        <div class="toolbar-actions">
          <button class="btn btn-primary" type="submit">Search</button>
          <button v-if="hasFilters" class="btn btn-plain" type="button" @click="clearFilters">Clear</button>
          <!-- E01-REQ-13 — full active roster as PDF; a plain download link so
               the browser handles the attachment (auth gate is on the API). -->
          <a class="btn btn-plain" href="/api/members/export" download>Export PDF</a>
        </div>
      </form>

      <p v-if="status === 'error'" class="form-error" role="alert">
        Could not load the member list. Please try again.
      </p>

      <!-- E01-REQ-15 — filters matched nothing -->
      <p v-else-if="!members || members.length === 0" class="empty">
        <template v-if="hasFilters">
          No members found. Try a different search or clear the filters.
        </template>
        <template v-else>No members yet. Use “New member” to add the first one.</template>
      </p>

      <ul v-else class="member-list">
        <li v-for="m in members" :key="m.id">
          <NuxtLink :to="`/members/${m.id}`" class="member-row">
            <span class="member-number">{{ m.displayNumber }}</span>
            <span class="member-name">{{ m.name }}</span>
            <span class="member-section">{{ m.section }}</span>
            <span v-if="m.missingContact" class="flag">No usable contact</span>
            <span v-if="m.deleted" class="badge badge-deleted">Deleted</span>
          </NuxtLink>
        </li>
      </ul>
    </main>
  </div>
</template>
