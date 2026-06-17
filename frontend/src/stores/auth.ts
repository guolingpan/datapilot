import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import axios from 'axios'

const API = import.meta.env.VITE_API_BASE ?? ''
const TOKEN_KEY = 'access_token'

export interface AuthUser {
  id: string
  username: string
  email: string | null
  role: 'admin' | 'user'
  is_active: boolean
}

export const useAuthStore = defineStore('auth', () => {
  const token = ref<string | null>(localStorage.getItem(TOKEN_KEY))
  const user  = ref<AuthUser | null>(null)

  const isLoggedIn = computed(() => !!token.value)
  const isAdmin    = computed(() => user.value?.role === 'admin')

  function setToken(t: string) {
    token.value = t
    localStorage.setItem(TOKEN_KEY, t)
  }

  function clearToken() {
    token.value = null
    user.value  = null
    localStorage.removeItem(TOKEN_KEY)
  }

  async function login(username: string, password: string): Promise<void> {
    // OAuth2PasswordRequestForm 要求 form-urlencoded
    const form = new URLSearchParams()
    form.append('username', username)
    form.append('password', password)

    const { data } = await axios.post(`${API}/api/auth/login`, form, {
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      withCredentials: true,   // 接收 httpOnly refresh cookie
    })
    setToken(data.access_token)
    user.value = data.user as AuthUser
  }

  async function logout(): Promise<void> {
    try {
      await axios.post(`${API}/api/auth/logout`, {}, {
        headers: { Authorization: `Bearer ${token.value}` },
        withCredentials: true,
      })
    } catch { /* ignore */ }
    clearToken()
  }

  async function refresh(): Promise<boolean> {
    try {
      const { data } = await axios.post(`${API}/api/auth/refresh`, {}, {
        withCredentials: true,
      })
      setToken(data.access_token)
      user.value = data.user as AuthUser
      return true
    } catch {
      clearToken()
      return false
    }
  }

  async function fetchMe(): Promise<void> {
    if (!token.value) return
    try {
      const { data } = await axios.get(`${API}/api/auth/me`, {
        headers: { Authorization: `Bearer ${token.value}` },
      })
      user.value = data as AuthUser
    } catch {
      clearToken()
    }
  }

  return { token, user, isLoggedIn, isAdmin, login, logout, refresh, fetchMe, setToken, clearToken }
})
