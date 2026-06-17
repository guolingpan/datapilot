import { createApp } from 'vue'
import { createPinia } from 'pinia'
import App from './App.vue'
import router from './router'
import './style.css'
// 初始化全局 axios interceptor（必须在 router 之后导入）
import './composables/useApi'

const app = createApp(App)
const pinia = createPinia()

app.use(pinia)
app.use(router)

// 如果本地有 token，先拉一次 /me 验证有效性
import { useAuthStore } from './stores/auth'
const auth = useAuthStore()
if (auth.token) {
  auth.fetchMe().catch(() => {
    // token 已失效，fetchMe 内部会 clearToken，路由守卫自动跳登录
  })
}

app.mount('#app')
