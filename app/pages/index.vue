<script setup lang="ts">
const auth = useAuthStore()
const { data: members, status } = await useFetch('/api/members')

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

      <p v-if="status === 'error'" class="form-error" role="alert">
        Could not load the member list. Please try again.
      </p>

      <p v-else-if="!members || members.length === 0" class="empty">
        No members yet. Use “New member” to add the first one.
      </p>

      <ul v-else class="member-list">
        <li v-for="m in members" :key="m.id">
          <NuxtLink :to="`/members/${m.id}`" class="member-row">
            <span class="member-number">{{ m.displayNumber }}</span>
            <span class="member-name">{{ m.name }}</span>
            <span class="member-section">{{ m.section }}</span>
            <span v-if="m.missingContact" class="flag">No usable contact</span>
          </NuxtLink>
        </li>
      </ul>
    </main>
  </div>
</template>
