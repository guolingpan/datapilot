/**
 * 全局 axios 实例，自动处理：
 * 1. 附加 Authorization: Bearer <token>
 * 2. 401 时自动用 refresh cookie 换新 token，重试原请求
 * 3. 二次 401 → 清除 token，跳转 /login
 */
import axios from 'axios'
import router from '@/router'
import { useAuthStore } from '@/stores/auth'

const API = import.meta.env.VITE_API_BASE ?? ''

export const api = axios.create({ baseURL: API, withCredentials: true })

let isRefreshing = false
// eslint-disable-next-line @typescript-eslint/no-explicit-any
let failedQueue: Array<{ resolve: (v: any) => void; reject: (e: any) => void }> = []

function processQueue(error: unknown, token: string | null) {
  failedQueue.forEach(({ resolve, reject }) => {
    if (error) reject(error)
    else resolve(token)
  })
  failedQueue = []
}

// 请求拦截：自动附加 token
api.interceptors.request.use((config) => {
  const auth = useAuthStore()
  if (auth.token) {
    config.headers.Authorization = `Bearer ${auth.token}`
  }
  return config
})

// 响应拦截：401 自动刷新
api.interceptors.response.use(
  (res) => res,
  async (error) => {
    const originalRequest = error.config

    if (error.response?.status !== 401 || originalRequest._retry) {
      return Promise.reject(error)
    }

    if (isRefreshing) {
      // 有其他请求在刷新中，排队等候新 token
      return new Promise((resolve, reject) => {
        failedQueue.push({ resolve, reject })
      }).then((token) => {
        originalRequest.headers.Authorization = `Bearer ${token}`
        return api(originalRequest)
      })
    }

    originalRequest._retry = true
    isRefreshing = true

    const auth = useAuthStore()
    const ok = await auth.refresh()
    isRefreshing = false

    if (ok) {
      processQueue(null, auth.token)
      originalRequest.headers.Authorization = `Bearer ${auth.token}`
      return api(originalRequest)
    } else {
      processQueue(new Error('Refresh failed'), null)
      router.push('/login')
      return Promise.reject(error)
    }
  },
)

export default api
