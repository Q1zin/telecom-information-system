import { defineStore } from 'pinia'
import { ref } from 'vue'

export const useAuthStore = defineStore('auth', () => {
  const accessToken = ref<string | null>(localStorage.getItem('access_token'))
  const user = ref<{ id: number; username: string } | null>(null)

  function setToken(token: string) {
    accessToken.value = token
    localStorage.setItem('access_token', token)
  }

  function logout() {
    accessToken.value = null
    user.value = null
    localStorage.removeItem('access_token')
  }

  return { accessToken, user, setToken, logout }
})
