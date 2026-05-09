<script setup lang="ts">
import { ref } from 'vue'
import api from '@/api/client'
import { useAuthStore } from '@/stores/auth'
import { useRouter } from 'vue-router'

const username = ref('')
const password = ref('')
const error = ref<string | null>(null)
const auth = useAuthStore()
const router = useRouter()

async function submit() {
  error.value = null
  try {
    const { data } = await api.post('/auth/login', {
      username: username.value,
      password: password.value
    })
    auth.setToken(data.access_token)
    router.push('/')
  } catch (e: any) {
    error.value = e?.response?.data?.message ?? 'Ошибка входа'
  }
}
</script>

<template>
  <h1>Вход</h1>
  <form @submit.prevent="submit">
    <label>
      Логин
      <input v-model="username" type="text" required />
    </label>
    <label>
      Пароль
      <input v-model="password" type="password" required />
    </label>
    <button type="submit">Войти</button>
    <p v-if="error" class="error">{{ error }}</p>
  </form>
</template>
