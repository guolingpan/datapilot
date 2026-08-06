<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { adminApi, type AdminUser } from '@/api'

const emit = defineEmits<{ close: [] }>()

/** Extract axios error detail from an unknown caught value */
function errDetail(e: unknown, fallback: string): string {
  return (e as { response?: { data?: { detail?: string } } })?.response?.data?.detail ?? fallback
}

// ── State ──────────────────────────────────────────────────────────────────────
const users = ref<AdminUser[]>([])
const loading = ref(false)
const error = ref('')
const showAddForm = ref(false)

// Add form
const form = ref({ username: '', password: '', email: '', role: 'user' })
const formError = ref('')
const formLoading = ref(false)

// Delete confirm
const confirmDeleteId = ref<string | null>(null)

// ── Load ───────────────────────────────────────────────────────────────────────
async function loadUsers() {
  loading.value = true
  error.value = ''
  try {
    const res = await adminApi.listUsers()
    users.value = res.users
  } catch (e: unknown) {
    error.value = errDetail(e, '加载失败')
  } finally {
    loading.value = false
  }
}

onMounted(loadUsers)

// ── Add user ───────────────────────────────────────────────────────────────────
async function submitAdd() {
  if (!form.value.username || !form.value.password) {
    formError.value = '用户名和密码必填'
    return
  }
  formLoading.value = true
  formError.value = ''
  try {
    await adminApi.createUser({
      username: form.value.username,
      password: form.value.password,
      email: form.value.email || undefined,
      role: form.value.role,
    })
    form.value = { username: '', password: '', email: '', role: 'user' }
    showAddForm.value = false
    await loadUsers()
  } catch (e: unknown) {
    formError.value = errDetail(e, '创建失败')
  } finally {
    formLoading.value = false
  }
}

// ── Toggle active ──────────────────────────────────────────────────────────────
async function toggleActive(u: AdminUser) {
  try {
    await adminApi.updateUser(u.id, { is_active: !u.is_active })
    u.is_active = !u.is_active
  } catch (e: unknown) {
    error.value = errDetail(e, '操作失败')
  }
}

// ── Change role ────────────────────────────────────────────────────────────────
async function toggleRole(u: AdminUser) {
  const newRole = u.role === 'admin' ? 'user' : 'admin'
  try {
    await adminApi.updateUser(u.id, { role: newRole })
    u.role = newRole
  } catch (e: unknown) {
    error.value = errDetail(e, '操作失败')
  }
}

// ── Delete ─────────────────────────────────────────────────────────────────────
async function deleteUser(id: string) {
  try {
    await adminApi.deleteUser(id)
    users.value = users.value.filter(u => u.id !== id)
  } catch (e: unknown) {
    error.value = errDetail(e, '删除失败')
  } finally {
    confirmDeleteId.value = null
  }
}

// ── Kick ───────────────────────────────────────────────────────────────────────
async function kickUser(u: AdminUser) {
  try {
    await adminApi.kickUser(u.id)
    error.value = ''
  } catch (e: unknown) {
    error.value = errDetail(e, '踢出失败')
  }
}

function formatDate(s: string) {
  return s ? s.replace('T', ' ').slice(0, 16) : '-'
}
</script>

<template>
  <!-- Backdrop -->
  <div
    class="fixed inset-0 z-[200] bg-black/60 backdrop-blur-sm flex items-center justify-center"
    @click.self="emit('close')"
  >
    <!-- Modal -->
    <div role="dialog" aria-modal="true" aria-label="用户管理"
      class="bg-slate-900 border border-slate-700 rounded-xl w-[760px] max-h-[82vh] flex flex-col shadow-2xl">

      <!-- Header -->
      <div class="flex items-center justify-between px-6 py-4 border-b border-slate-700 shrink-0">
        <div class="flex items-center gap-2.5">
          <div class="w-6 h-6 rounded-md bg-violet-600/20 border border-violet-600/40 flex items-center justify-center">
            <svg class="w-3.5 h-3.5 text-violet-400" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                d="M12 4.354a4 4 0 110 5.292M15 21H3v-1a6 6 0 0112 0v1zm0 0h6v-1a6 6 0 00-9-5.197M13 7a4 4 0 11-8 0 4 4 0 018 0z" />
            </svg>
          </div>
          <span class="text-sm font-semibold text-slate-100">用户管理</span>
          <span class="text-xs text-slate-500 ml-1">共 {{ users.length }} 个用户</span>
        </div>
        <button
          class="text-slate-500 hover:text-slate-300 transition-colors p-1 rounded"
          aria-label="关闭"
          @click="emit('close')"
        >
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12" />
          </svg>
        </button>
      </div>

      <!-- Error banner -->
      <div v-if="error" role="alert" class="mx-6 mt-3 px-3 py-2 bg-red-900/30 border border-red-700/50 rounded-lg text-xs text-red-300 flex items-center justify-between shrink-0">
        <span>{{ error }}</span>
        <button class="text-red-400 hover:text-red-200 ml-2" @click="error = ''">×</button>
      </div>

      <!-- Toolbar -->
      <div class="px-6 py-3 flex items-center justify-between shrink-0">
        <span class="text-xs text-slate-500">管理员可添加、禁用或删除用户</span>
        <button
          class="flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium bg-violet-600 hover:bg-violet-500 text-white transition-colors"
          @click="showAddForm = !showAddForm"
        >
          <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4" />
          </svg>
          添加用户
        </button>
      </div>

      <!-- Add user form -->
      <div v-if="showAddForm" class="mx-6 mb-3 p-4 bg-slate-800/60 border border-slate-700 rounded-lg shrink-0">
        <p class="text-xs font-medium text-slate-300 mb-3">新建用户</p>
        <div class="grid grid-cols-2 gap-3 mb-3">
          <div>
            <label class="text-xs text-slate-400 mb-1 block">用户名 <span class="text-red-400">*</span></label>
            <input
              v-model="form.username"
              type="text"
              placeholder="输入用户名"
              class="w-full bg-slate-900 border border-slate-600 rounded-md px-3 py-1.5 text-xs text-slate-200 placeholder-slate-500 focus:outline-none focus:border-violet-500"
            />
          </div>
          <div>
            <label class="text-xs text-slate-400 mb-1 block">密码 <span class="text-red-400">*</span></label>
            <input
              v-model="form.password"
              type="password"
              placeholder="设置密码"
              class="w-full bg-slate-900 border border-slate-600 rounded-md px-3 py-1.5 text-xs text-slate-200 placeholder-slate-500 focus:outline-none focus:border-violet-500"
            />
          </div>
          <div>
            <label class="text-xs text-slate-400 mb-1 block">邮箱（可选）</label>
            <input
              v-model="form.email"
              type="email"
              placeholder="user@example.com"
              class="w-full bg-slate-900 border border-slate-600 rounded-md px-3 py-1.5 text-xs text-slate-200 placeholder-slate-500 focus:outline-none focus:border-violet-500"
            />
          </div>
          <div>
            <label class="text-xs text-slate-400 mb-1 block">角色</label>
            <select
              v-model="form.role"
              class="w-full bg-slate-900 border border-slate-600 rounded-md px-3 py-1.5 text-xs text-slate-200 focus:outline-none focus:border-violet-500"
            >
              <option value="user">普通用户</option>
              <option value="admin">管理员</option>
            </select>
          </div>
        </div>
        <div v-if="formError" role="alert" class="text-xs text-red-400 mb-2">{{ formError }}</div>
        <div class="flex gap-2">
          <button
            class="px-4 py-1.5 rounded-md text-xs font-medium bg-violet-600 hover:bg-violet-500 text-white transition-colors disabled:opacity-50"
            :disabled="formLoading"
            @click="submitAdd"
          >
            {{ formLoading ? '创建中...' : '确认创建' }}
          </button>
          <button
            class="px-4 py-1.5 rounded-md text-xs font-medium text-slate-400 hover:text-slate-200 hover:bg-slate-700 transition-colors"
            @click="showAddForm = false; formError = ''"
          >
            取消
          </button>
        </div>
      </div>

      <!-- User table -->
      <div class="flex-1 overflow-y-auto px-6 pb-5 min-h-0">
        <div v-if="loading" class="text-center py-10 text-xs text-slate-500">加载中...</div>

        <table v-else class="w-full text-xs">
          <thead class="sticky top-0 bg-slate-900 z-10">
            <tr class="text-slate-500 border-b border-slate-700/60">
              <th class="text-left py-2.5 pr-4 font-medium w-[140px]">用户名</th>
              <th class="text-left py-2.5 pr-4 font-medium">邮箱</th>
              <th class="text-left py-2.5 pr-4 font-medium w-[80px]">角色</th>
              <th class="text-left py-2.5 pr-4 font-medium w-[60px]">状态</th>
              <th class="text-left py-2.5 pr-4 font-medium w-[120px]">创建时间</th>
              <th class="text-right py-2.5 font-medium w-[160px]">操作</th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="u in users"
              :key="u.id"
              class="border-b border-slate-800/60 hover:bg-slate-800/30 transition-colors"
            >
              <!-- Username -->
              <td class="py-3 pr-4">
                <div class="flex items-center gap-2">
                  <div class="w-6 h-6 rounded-full bg-gradient-to-br from-violet-600 to-blue-600 flex items-center justify-center text-[10px] font-bold text-white shrink-0">
                    {{ u.username[0]?.toUpperCase() }}
                  </div>
                  <span class="text-slate-200 font-medium">{{ u.username }}</span>
                </div>
              </td>
              <!-- Email -->
              <td class="py-3 pr-4 text-slate-400">{{ u.email ?? '—' }}</td>
              <!-- Role -->
              <td class="py-3 pr-4">
                <button
                  class="px-2 py-0.5 rounded text-[10px] font-medium transition-colors"
                  :class="u.role === 'admin'
                    ? 'bg-amber-900/30 text-amber-400 border border-amber-700/40 hover:bg-amber-800/40'
                    : 'bg-slate-700/50 text-slate-400 border border-slate-600/40 hover:bg-slate-700'"
                  :title="u.role === 'admin' ? '点击降为普通用户' : '点击提升为管理员'"
                  @click="toggleRole(u)"
                >
                  {{ u.role === 'admin' ? '管理员' : '普通用户' }}
                </button>
              </td>
              <!-- Status -->
              <td class="py-3 pr-4">
                <button
                  class="flex items-center gap-1 px-2 py-0.5 rounded text-[10px] font-medium transition-colors"
                  :class="u.is_active
                    ? 'bg-emerald-900/30 text-emerald-400 border border-emerald-700/40 hover:bg-red-900/30 hover:text-red-400 hover:border-red-700/40'
                    : 'bg-red-900/30 text-red-400 border border-red-700/40 hover:bg-emerald-900/30 hover:text-emerald-400 hover:border-emerald-700/40'"
                  :title="u.is_active ? '点击禁用' : '点击启用'"
                  @click="toggleActive(u)"
                >
                  <span class="w-1.5 h-1.5 rounded-full" :class="u.is_active ? 'bg-emerald-400' : 'bg-red-400'" />
                  {{ u.is_active ? '启用' : '禁用' }}
                </button>
              </td>
              <!-- Created at -->
              <td class="py-3 pr-4 text-slate-500">{{ formatDate(u.created_at) }}</td>
              <!-- Actions -->
              <td class="py-3 text-right">
                <div v-if="confirmDeleteId === u.id" class="flex items-center justify-end gap-1.5">
                  <span class="text-slate-400">确认删除？</span>
                  <button
                    class="px-2 py-0.5 rounded text-[10px] bg-red-700 hover:bg-red-600 text-white transition-colors"
                    @click="deleteUser(u.id)"
                  >删除</button>
                  <button
                    class="px-2 py-0.5 rounded text-[10px] text-slate-400 hover:text-slate-200 hover:bg-slate-700 transition-colors"
                    @click="confirmDeleteId = null"
                  >取消</button>
                </div>
                <div v-else class="flex items-center justify-end gap-2">
                  <!-- Kick -->
                  <button
                    class="text-slate-500 hover:text-amber-400 transition-colors p-1 rounded"
                    title="强制下线（吊销所有 token）"
                    @click="kickUser(u)"
                  >
                    <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                      <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                        d="M17 16l4-4m0 0l-4-4m4 4H7m6 4v1a3 3 0 01-3 3H6a3 3 0 01-3-3V7a3 3 0 013-3h4a3 3 0 013 3v1" />
                    </svg>
                  </button>
                  <!-- Delete -->
                  <button
                    class="text-slate-500 hover:text-red-400 transition-colors p-1 rounded"
                    title="删除用户"
                    @click="confirmDeleteId = u.id"
                  >
                    <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                      <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2"
                        d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
                    </svg>
                  </button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>

        <div v-if="!loading && users.length === 0" class="text-center py-10 text-xs text-slate-500">
          暂无用户数据
        </div>
      </div>

    </div>
  </div>
</template>
