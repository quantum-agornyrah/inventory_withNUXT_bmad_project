<script setup lang="ts">
import { ref } from 'vue'

const auth = useAuthStore()
const name = ref('')
const password = ref('')
const error = ref('')
const busy = ref(false)

// Already signed in? Straight to the list.
if (!auth.checked) {
  await auth.fetchMe()
}
if (auth.user) {
  await navigateTo('/')
}

async function submit() {
  if (busy.value) return
  error.value = ''
  busy.value = true
  const res = await auth.signIn(name.value.trim(), password.value)
  busy.value = false
  if (res.ok) {
    await navigateTo('/')
  } else {
    error.value = res.error ?? 'Invalid name or password.'
  }
}
</script>

<template>
  <div class="login-wrap">
    <header class="app-header">
      <div class="header-inner">
        <div>
          <h1>CYO Membership</h1>
          <p class="subtitle">St. John the Baptist Parish — Catholic Youth Organization, Akwaley, Kasoa</p>
        </div>
      </div>
    </header>

    <main class="container" style="padding-top: 0">
      <div class="login-card">
        <h2>Secretary sign in</h2>
        <form @submit.prevent="submit">
          <div class="field">
            <label for="login-name">Name</label>
            <input
              id="login-name"
              v-model="name"
              type="text"
              autocomplete="username"
              autofocus
              required
            />
          </div>
          <div class="field">
            <label for="login-password">Password</label>
            <input
              id="login-password"
              v-model="password"
              type="password"
              autocomplete="current-password"
              required
            />
          </div>
          <p v-if="error" class="form-error" role="alert">{{ error }}</p>
          <button class="btn btn-primary" type="submit" :disabled="busy">
            {{ busy ? 'Signing in…' : 'Sign in' }}
          </button>
        </form>
      </div>
    </main>

    <footer class="login-footer">
      For God and Ghana · Thanks Be to God
    </footer>
  </div>
</template>
