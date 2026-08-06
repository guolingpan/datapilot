<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const router   = useRouter()
const auth     = useAuthStore()

const username = ref('')
const password = ref('')
const loading  = ref(false)
const error    = ref('')

async function handleLogin() {
  if (!username.value.trim() || !password.value) return
  loading.value = true
  error.value   = ''
  try {
    await auth.login(username.value.trim(), password.value)
    router.push('/')
  } catch (e: unknown) {
    const axiosDetail = (e as { response?: { data?: { detail?: string } } })?.response?.data?.detail
    const errMsg = (e instanceof Error) ? e.message : undefined
    error.value = axiosDetail ?? errMsg ?? '登录失败'
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="min-h-screen bg-[#0f172a] flex items-center justify-center px-4">
    <div class="w-full max-w-sm">

      <!-- Logo -->
      <div class="flex flex-col items-center mb-8">
        <div class="w-12 h-12 rounded-xl bg-gradient-to-br from-blue-500 to-cyan-600 flex items-center justify-center mb-4 shadow-lg">
          <svg class="w-6 h-6 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
              d="M4 7v10c0 2.21 3.582 4 8 4s8-1.79 8-4V7M4 7c0 2.21 3.582 4 8 4s8-1.79 8-4M4 7c0-2.21 3.582 4 8 4s8 1.79 8 4" />
          </svg>
        </div>
        <h1 class="text-xl font-semibold text-slate-100">数仓助手</h1>
        <p class="text-sm text-slate-500 mt-1">登录以继续</p>
      </div>

      <!-- Card -->
      <div class="bg-slate-900 border border-slate-700/60 rounded-xl p-6 shadow-2xl">

        <form @submit.prevent="handleLogin" class="space-y-4">

          <!-- Username -->
          <div>
            <label class="block text-xs font-medium text-slate-400 mb-1.5">用户名</label>
            <input
              v-model="username"
              type="text"
              autocomplete="username"
              placeholder="请输入用户名"
              class="w-full bg-slate-800 border border-slate-700 text-slate-100 text-sm rounded-lg px-3 py-2.5
                     focus:outline-none focus:border-blue-500 focus:ring-1 focus:ring-blue-500/30
                     placeholder:text-slate-600 transition-colors"
              :disabled="loading"
            />
          </div>

          <!-- Password -->
          <div>
            <label class="block text-xs font-medium text-slate-400 mb-1.5">密码</label>
            <input
              v-model="password"
              type="password"
              autocomplete="current-password"
              placeholder="请输入密码"
              class="w-full bg-slate-800 border border-slate-700 text-slate-100 text-sm rounded-lg px-3 py-2.5
                     focus:outline-none focus:border-blue-500 focus:ring-1 focus:ring-blue-500/30
                     placeholder:text-slate-600 transition-colors"
              :disabled="loading"
            />
          </div>

          <!-- Error -->
          <div v-if="error" role="alert" class="flex items-start gap-2 text-xs text-red-400 bg-red-400/10 border border-red-400/20 rounded-lg px-3 py-2">
            <svg class="w-3.5 h-3.5 mt-0.5 shrink-0" fill="currentColor" viewBox="0 0 20 20">
              <path fill-rule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zm-7 4a1 1 0 11-2 0 1 1 0 012 0zm-1-9a1 1 0 00-1 1v4a1 1 0 102 0V6a1 1 0 00-1-1z" clip-rule="evenodd"/>
            </svg>
            {{ error }}
          </div>

          <!-- Submit -->
          <button
            type="submit"
            class="w-full flex items-center justify-center gap-2 py-2.5 rounded-lg text-sm font-semibold
                   bg-blue-600 hover:bg-blue-500 text-white transition-colors
                   disabled:opacity-50 disabled:cursor-not-allowed"
            :disabled="loading || !username.trim() || !password"
          >
            <svg v-if="loading" class="w-4 h-4 animate-spin" fill="none" viewBox="0 0 24 24">
              <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"/>
              <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v8H4z"/>
            </svg>
            {{ loading ? '登录中...' : '登录' }}
          </button>
        </form>
      </div>

      <p class="text-center text-xs text-slate-600 mt-6">
        没有账号？请联系管理员创建
      </p>
    </div>
  </div>
</template>
