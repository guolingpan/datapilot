export type FnCategory = '聚合' | '窗口' | '字符串' | '日期' | '条件' | '类型转换' | '位图'

export interface DialectExample {
  dialect: string   // key matching dialect selector
  label: string
  syntax: string
  example: string
}

export interface SqlFn {
  id: string
  name: string
  category: FnCategory
  description: string
  examples: DialectExample[]
}

export const SQL_FUNCTIONS: SqlFn[] = [
  // ── 聚合 ─────────────────────────────────────────────────────────────
  {
    id: 'count',
    name: 'COUNT',
    category: '聚合',
    description: '计算行数，COUNT(*) 含 NULL，COUNT(col) 排除 NULL',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: 'COUNT(*) / COUNT(DISTINCT col)', example: 'SELECT COUNT(*), COUNT(DISTINCT user_id) FROM dwd.orders' },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: 'COUNT(*) / COUNT(DISTINCT col)', example: 'SELECT COUNT(*), COUNT(DISTINCT user_id) FROM dwd.orders' },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: 'COUNT(*) / COUNT(DISTINCT col)', example: 'SELECT COUNT(*), COUNT(DISTINCT user_id) FROM dwd.orders' },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: 'count() / uniq(col)',            example: "SELECT count(), uniq(user_id) FROM dwd.orders" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: 'COUNT(*) / COUNT(DISTINCT col)', example: 'SELECT COUNT(*), COUNT(DISTINCT user_id) FROM `proj.dwd.orders`' },
    ],
  },
  {
    id: 'sum',
    name: 'SUM',
    category: '聚合',
    description: '求和，忽略 NULL 值',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: 'SUM(expr)',  example: 'SELECT dt, SUM(amount) AS total FROM dwd.orders GROUP BY dt' },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: 'SUM(expr)',  example: 'SELECT dt, SUM(amount) AS total FROM dwd.orders GROUP BY dt' },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: 'SUM(expr)',  example: 'SELECT dt, SUM(amount) AS total FROM dwd.orders GROUP BY dt' },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: 'sum(expr)',  example: 'SELECT dt, sum(amount) AS total FROM dwd.orders GROUP BY dt' },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: 'SUM(expr)',  example: 'SELECT dt, SUM(amount) AS total FROM `proj.dwd.orders` GROUP BY dt' },
    ],
  },
  {
    id: 'avg',
    name: 'AVG',
    category: '聚合',
    description: '计算平均值，忽略 NULL',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: 'AVG(expr)', example: 'SELECT AVG(price) FROM dwd.orders' },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: 'AVG(expr)', example: 'SELECT AVG(price) FROM dwd.orders' },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: 'avg(expr)', example: 'SELECT avg(price) FROM dwd.orders' },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: 'AVG(expr)', example: 'SELECT AVG(price) FROM `proj.dwd.orders`' },
    ],
  },
  {
    id: 'collect_list',
    name: 'collect_list / ARRAY_AGG',
    category: '聚合',
    description: '将分组内的值收集为数组（含重复），各方言名称不同',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: 'collect_list(col)',    example: 'SELECT user_id, collect_list(order_id) FROM dwd.orders GROUP BY user_id' },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: 'collect_list(col)',    example: 'SELECT user_id, collect_list(order_id) FROM dwd.orders GROUP BY user_id' },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: 'array_agg(col)',       example: 'SELECT user_id, array_agg(order_id) FROM dwd.orders GROUP BY user_id' },
      { dialect: 'doris',      label: 'Doris',      syntax: 'group_concat(col)',    example: "SELECT user_id, group_concat(order_id, ',') FROM dwd.orders GROUP BY user_id" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: 'groupArray(col)',      example: 'SELECT user_id, groupArray(order_id) FROM dwd.orders GROUP BY user_id' },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: 'ARRAY_AGG(col)',       example: 'SELECT user_id, ARRAY_AGG(order_id) FROM `proj.dwd.orders` GROUP BY user_id' },
      { dialect: 'postgres',   label: 'PostgreSQL', syntax: 'ARRAY_AGG(col)',       example: 'SELECT user_id, ARRAY_AGG(order_id) FROM dwd.orders GROUP BY user_id' },
    ],
  },

  // ── 位图 ─────────────────────────────────────────────────────────────
  {
    id: 'bitmap_union_count',
    name: 'BITMAP_UNION_COUNT',
    category: '位图',
    description: 'StarRocks/Doris 精确去重，基于 BITMAP 类型，性能远优于 COUNT DISTINCT',
    examples: [
      { dialect: 'starrocks', label: 'StarRocks', syntax: 'BITMAP_UNION_COUNT(bitmap_col)',
        example: 'SELECT dt, BITMAP_UNION_COUNT(user_bitmap) AS uv\nFROM ads.user_uv_bitmap\nGROUP BY dt' },
      { dialect: 'doris',     label: 'Doris',     syntax: 'BITMAP_UNION_COUNT(bitmap_col)',
        example: 'SELECT dt, BITMAP_UNION_COUNT(user_bitmap) AS uv\nFROM ads.user_uv_bitmap\nGROUP BY dt' },
    ],
  },
  {
    id: 'bitmap_to_array',
    name: 'BITMAP_TO_ARRAY',
    category: '位图',
    description: '将 BITMAP 转为数组，可遍历每个 uid。StarRocks/Doris 支持',
    examples: [
      { dialect: 'starrocks', label: 'StarRocks', syntax: 'BITMAP_TO_ARRAY(bitmap_col)',
        example: 'SELECT BITMAP_TO_ARRAY(user_bitmap) AS uid_list FROM ads.user_uv_bitmap LIMIT 1' },
      { dialect: 'doris',     label: 'Doris',     syntax: 'BITMAP_TO_ARRAY(bitmap_col)',
        example: 'SELECT BITMAP_TO_ARRAY(user_bitmap) AS uid_list FROM ads.user_uv_bitmap LIMIT 1' },
    ],
  },

  // ── 窗口 ─────────────────────────────────────────────────────────────
  {
    id: 'row_number',
    name: 'ROW_NUMBER',
    category: '窗口',
    description: '分区内唯一连续编号（无并列），常用于去重取最新一条',
    examples: [
      { dialect: 'hive',      label: 'Hive',      syntax: 'ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)',
        example: 'SELECT *, ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY create_time DESC) AS rn\nFROM dwd.orders' },
      { dialect: 'starrocks', label: 'StarRocks', syntax: 'ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)',
        example: 'SELECT *, ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY create_time DESC) AS rn\nFROM dwd.orders' },
      { dialect: 'spark',     label: 'Spark SQL', syntax: 'ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)',
        example: 'SELECT *, ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY create_time DESC) AS rn\nFROM dwd.orders' },
      { dialect: 'clickhouse',label: 'ClickHouse',syntax: 'row_number() OVER (PARTITION BY ... ORDER BY ...)',
        example: 'SELECT *, row_number() OVER (PARTITION BY user_id ORDER BY create_time DESC) AS rn\nFROM dwd.orders' },
      { dialect: 'bigquery',  label: 'BigQuery',  syntax: 'ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)',
        example: 'SELECT *, ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY create_time DESC) AS rn\nFROM `proj.dwd.orders`' },
    ],
  },
  {
    id: 'rank',
    name: 'RANK / DENSE_RANK',
    category: '窗口',
    description: 'RANK 有跳号（并列后跳），DENSE_RANK 无跳号',
    examples: [
      { dialect: 'hive',      label: 'Hive',      syntax: 'RANK() / DENSE_RANK() OVER (...)',
        example: 'SELECT user_id, amount,\n  RANK() OVER (ORDER BY amount DESC) AS rnk,\n  DENSE_RANK() OVER (ORDER BY amount DESC) AS dense_rnk\nFROM dwd.orders' },
      { dialect: 'starrocks', label: 'StarRocks', syntax: 'RANK() / DENSE_RANK() OVER (...)',
        example: 'SELECT user_id, amount,\n  RANK() OVER (ORDER BY amount DESC) AS rnk,\n  DENSE_RANK() OVER (ORDER BY amount DESC) AS dense_rnk\nFROM dwd.orders' },
      { dialect: 'clickhouse',label: 'ClickHouse',syntax: 'rank() / dense_rank() OVER (...)',
        example: 'SELECT user_id, amount,\n  rank() OVER (ORDER BY amount DESC) AS rnk\nFROM dwd.orders' },
    ],
  },
  {
    id: 'lag_lead',
    name: 'LAG / LEAD',
    category: '窗口',
    description: '取分区内前 N 行（LAG）或后 N 行（LEAD）的值，常用于环比计算',
    examples: [
      { dialect: 'hive',      label: 'Hive',      syntax: 'LAG(col, n, default) OVER (...)',
        example: "SELECT dt, gmv,\n  LAG(gmv, 1, 0) OVER (ORDER BY dt) AS prev_gmv\nFROM ads.daily_gmv" },
      { dialect: 'starrocks', label: 'StarRocks', syntax: 'LAG(col, n, default) OVER (...)',
        example: "SELECT dt, gmv,\n  LAG(gmv, 1, 0) OVER (ORDER BY dt) AS prev_gmv\nFROM ads.daily_gmv" },
      { dialect: 'spark',     label: 'Spark SQL', syntax: 'LAG(col, n, default) OVER (...)',
        example: "SELECT dt, gmv,\n  LAG(gmv, 1, 0) OVER (ORDER BY dt) AS prev_gmv\nFROM ads.daily_gmv" },
      { dialect: 'clickhouse',label: 'ClickHouse',syntax: 'lagInFrame(col, n, default) OVER (...)',
        example: "SELECT dt, gmv,\n  lagInFrame(gmv, 1, 0) OVER (ORDER BY dt ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS prev_gmv\nFROM ads.daily_gmv" },
      { dialect: 'bigquery',  label: 'BigQuery',  syntax: 'LAG(col, n) OVER (...)',
        example: "SELECT dt, gmv, LAG(gmv, 1) OVER (ORDER BY dt) AS prev_gmv\nFROM `proj.ads.daily_gmv`" },
    ],
  },
  {
    id: 'sum_over',
    name: 'SUM (累计/滑窗)',
    category: '窗口',
    description: '窗口内累计求和或滑动求和',
    examples: [
      { dialect: 'hive',      label: 'Hive',      syntax: 'SUM(col) OVER (PARTITION BY ... ORDER BY ... ROWS BETWEEN ...)',
        example: 'SELECT dt, gmv,\n  SUM(gmv) OVER (ORDER BY dt ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_gmv\nFROM ads.daily_gmv' },
      { dialect: 'starrocks', label: 'StarRocks', syntax: 'SUM(col) OVER (...)',
        example: 'SELECT dt, gmv,\n  SUM(gmv) OVER (ORDER BY dt ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_gmv\nFROM ads.daily_gmv' },
      { dialect: 'clickhouse',label: 'ClickHouse',syntax: 'sum(col) OVER (ORDER BY ... ROWS BETWEEN ...)',
        example: 'SELECT dt, gmv,\n  sum(gmv) OVER (ORDER BY dt ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_gmv\nFROM ads.daily_gmv' },
    ],
  },

  // ── 字符串 ───────────────────────────────────────────────────────────
  {
    id: 'concat',
    name: 'CONCAT / ||',
    category: '字符串',
    description: '字符串拼接，部分方言支持 || 操作符',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "CONCAT(s1, s2, ...) / CONCAT_WS(sep, s1, s2)",  example: "SELECT CONCAT(first_name, ' ', last_name) AS name FROM dim.users" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "CONCAT(s1, s2, ...) / CONCAT_WS(sep, ...)",     example: "SELECT CONCAT(first_name, ' ', last_name) AS name FROM dim.users" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "concat(s1, s2) / s1 || s2",                     example: "SELECT concat(first_name, ' ', last_name) AS name FROM dim.users" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "CONCAT(s1, s2, ...) / s1 || s2",               example: "SELECT CONCAT(first_name, ' ', last_name) AS name FROM `proj.dim.users`" },
      { dialect: 'postgres',   label: 'PostgreSQL', syntax: "s1 || s2 / CONCAT(s1, s2)",                     example: "SELECT first_name || ' ' || last_name AS name FROM dim.users" },
    ],
  },
  {
    id: 'substring',
    name: 'SUBSTRING / SUBSTR',
    category: '字符串',
    description: '截取子字符串，起始位置从 1 开始',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: 'SUBSTR(str, pos, len)',       example: "SELECT SUBSTR(order_id, 1, 8) AS prefix FROM dwd.orders" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: 'SUBSTRING(str, pos, len)',    example: "SELECT SUBSTRING(order_id, 1, 8) AS prefix FROM dwd.orders" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: 'substring(str, offset, len)', example: "SELECT substring(order_id, 1, 8) AS prefix FROM dwd.orders" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: 'SUBSTR(str, pos, len)',       example: "SELECT SUBSTR(order_id, 1, 8) AS prefix FROM `proj.dwd.orders`" },
    ],
  },
  {
    id: 'regexp_replace',
    name: 'REGEXP_REPLACE',
    category: '字符串',
    description: '正则替换，ClickHouse 使用 replaceRegexpAll',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "REGEXP_REPLACE(str, pattern, repl)",    example: "SELECT REGEXP_REPLACE(phone, '[^0-9]', '') AS clean_phone FROM dim.users" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "REGEXP_REPLACE(str, pattern, repl)",    example: "SELECT REGEXP_REPLACE(phone, '[^0-9]', '') AS clean_phone FROM dim.users" },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: "REGEXP_REPLACE(str, pattern, repl)",    example: "SELECT REGEXP_REPLACE(phone, '[^0-9]', '') AS clean_phone FROM dim.users" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "replaceRegexpAll(str, pattern, repl)",  example: "SELECT replaceRegexpAll(phone, '[^0-9]', '') AS clean_phone FROM dim.users" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "REGEXP_REPLACE(str, pattern, repl)",    example: "SELECT REGEXP_REPLACE(phone, r'[^0-9]', '') AS clean_phone FROM `proj.dim.users`" },
    ],
  },
  {
    id: 'split_part',
    name: 'SPLIT_PART / split',
    category: '字符串',
    description: '按分隔符切分并取第 N 段',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "SPLIT(str, delim)[idx]",             example: "SELECT SPLIT(path, '/')[1] AS category FROM dwd.events" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "SPLIT_PART(str, delim, n)",           example: "SELECT SPLIT_PART(path, '/', 2) AS category FROM dwd.events" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "splitByString(delim, str)[n]",        example: "SELECT splitByString('/', path)[2] AS category FROM dwd.events" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "SPLIT(str, delim)[OFFSET(n)]",        example: "SELECT SPLIT(path, '/')[OFFSET(1)] AS category FROM `proj.dwd.events`" },
      { dialect: 'postgres',   label: 'PostgreSQL', syntax: "SPLIT_PART(str, delim, n)",           example: "SELECT SPLIT_PART(path, '/', 2) AS category FROM dwd.events" },
    ],
  },

  // ── 日期 ─────────────────────────────────────────────────────────────
  {
    id: 'date_format',
    name: 'DATE_FORMAT / FORMAT_DATE',
    category: '日期',
    description: '将日期格式化为字符串，各方言格式符略有差异',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "DATE_FORMAT(dt, 'yyyy-MM-dd')",         example: "SELECT DATE_FORMAT(create_time, 'yyyy-MM-dd') AS dt FROM dwd.orders" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "DATE_FORMAT(dt, '%Y-%m-%d')",           example: "SELECT DATE_FORMAT(create_time, '%Y-%m-%d') AS dt FROM dwd.orders" },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: "DATE_FORMAT(dt, 'yyyy-MM-dd')",         example: "SELECT DATE_FORMAT(create_time, 'yyyy-MM-dd') AS dt FROM dwd.orders" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "formatDateTime(dt, '%Y-%m-%d')",        example: "SELECT formatDateTime(create_time, '%Y-%m-%d') AS dt FROM dwd.orders" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "FORMAT_DATE('%Y-%m-%d', DATE(dt))",     example: "SELECT FORMAT_DATE('%Y-%m-%d', DATE(create_time)) AS dt FROM `proj.dwd.orders`" },
      { dialect: 'mysql',      label: 'MySQL',      syntax: "DATE_FORMAT(dt, '%Y-%m-%d')",           example: "SELECT DATE_FORMAT(create_time, '%Y-%m-%d') AS dt FROM orders" },
    ],
  },
  {
    id: 'date_trunc',
    name: 'DATE_TRUNC / TRUNC',
    category: '日期',
    description: '截断到指定粒度（月、周、日等），用于分组统计',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "TRUNC(dt, 'MM') / date_trunc('month', dt)",  example: "SELECT TRUNC(create_time, 'MM') AS month FROM dwd.orders" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "DATE_TRUNC('month', dt)",                    example: "SELECT DATE_TRUNC('month', create_time) AS month FROM dwd.orders GROUP BY 1" },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: "DATE_TRUNC('month', dt) / TRUNC(dt, 'MM')",  example: "SELECT DATE_TRUNC('month', create_time) AS month FROM dwd.orders" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "toStartOfMonth(dt)",                         example: "SELECT toStartOfMonth(create_time) AS month FROM dwd.orders GROUP BY 1" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "DATE_TRUNC(DATE(dt), MONTH)",                example: "SELECT DATE_TRUNC(DATE(create_time), MONTH) AS month FROM `proj.dwd.orders`" },
      { dialect: 'postgres',   label: 'PostgreSQL', syntax: "DATE_TRUNC('month', dt)",                    example: "SELECT DATE_TRUNC('month', create_time) AS month FROM dwd.orders" },
    ],
  },
  {
    id: 'datediff',
    name: 'DATEDIFF',
    category: '日期',
    description: '计算两个日期之间的天数差',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "DATEDIFF(end, start)",                       example: "SELECT DATEDIFF('2024-04-20', '2024-04-01') AS days" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "DATEDIFF(end, start)",                       example: "SELECT DATEDIFF('2024-04-20', '2024-04-01') AS days" },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: "DATEDIFF(end, start)",                       example: "SELECT DATEDIFF('2024-04-20', '2024-04-01') AS days" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "dateDiff('day', start, end)",                example: "SELECT dateDiff('day', toDate('2024-04-01'), toDate('2024-04-20')) AS days" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "DATE_DIFF(end, start, DAY)",                 example: "SELECT DATE_DIFF(DATE '2024-04-20', DATE '2024-04-01', DAY) AS days" },
      { dialect: 'mysql',      label: 'MySQL',      syntax: "DATEDIFF(end, start)",                       example: "SELECT DATEDIFF('2024-04-20', '2024-04-01') AS days" },
    ],
  },
  {
    id: 'date_add',
    name: 'DATE_ADD / INTERVAL',
    category: '日期',
    description: '在日期上加减天数或其他时间单位',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "DATE_ADD(dt, n) / dt + INTERVAL n DAY",      example: "SELECT DATE_ADD('2024-04-01', 7) AS next_week" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "DATE_ADD(dt, INTERVAL n DAY)",               example: "SELECT DATE_ADD('2024-04-01', INTERVAL 7 DAY) AS next_week" },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: "DATE_ADD(dt, n)",                            example: "SELECT DATE_ADD('2024-04-01', 7) AS next_week" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "addDays(dt, n)",                             example: "SELECT addDays(toDate('2024-04-01'), 7) AS next_week" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "DATE_ADD(dt, INTERVAL n DAY)",               example: "SELECT DATE_ADD(DATE '2024-04-01', INTERVAL 7 DAY) AS next_week" },
      { dialect: 'mysql',      label: 'MySQL',      syntax: "DATE_ADD(dt, INTERVAL n DAY)",               example: "SELECT DATE_ADD('2024-04-01', INTERVAL 7 DAY) AS next_week" },
    ],
  },
  {
    id: 'now',
    name: 'NOW / CURRENT_DATE',
    category: '日期',
    description: '获取当前时间戳或日期',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "CURRENT_DATE / CURRENT_TIMESTAMP",     example: "SELECT CURRENT_DATE, CURRENT_TIMESTAMP" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "NOW() / CURDATE()",                    example: "SELECT NOW(), CURDATE()" },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: "CURRENT_DATE() / CURRENT_TIMESTAMP()", example: "SELECT CURRENT_DATE(), CURRENT_TIMESTAMP()" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "now() / today()",                      example: "SELECT now(), today()" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "CURRENT_DATE() / CURRENT_TIMESTAMP()", example: "SELECT CURRENT_DATE(), CURRENT_TIMESTAMP()" },
      { dialect: 'mysql',      label: 'MySQL',      syntax: "NOW() / CURDATE()",                    example: "SELECT NOW(), CURDATE()" },
    ],
  },

  // ── 条件 ─────────────────────────────────────────────────────────────
  {
    id: 'if',
    name: 'IF / IFF',
    category: '条件',
    description: '简单条件判断，等价于 CASE WHEN ... THEN ... ELSE ... END',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "IF(condition, true_val, false_val)",   example: "SELECT IF(status = 1, '有效', '无效') AS status_label FROM dwd.orders" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "IF(condition, true_val, false_val)",   example: "SELECT IF(status = 1, '有效', '无效') AS status_label FROM dwd.orders" },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: "IF(condition, true_val, false_val)",   example: "SELECT IF(status = 1, '有效', '无效') AS status_label FROM dwd.orders" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "if(condition, true_val, false_val)",   example: "SELECT if(status = 1, '有效', '无效') AS status_label FROM dwd.orders" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "IF(condition, true_val, false_val)",   example: "SELECT IF(status = 1, '有效', '无效') AS status_label FROM `proj.dwd.orders`" },
      { dialect: 'mysql',      label: 'MySQL',      syntax: "IF(condition, true_val, false_val)",   example: "SELECT IF(status = 1, '有效', '无效') AS status_label FROM orders" },
    ],
  },
  {
    id: 'coalesce',
    name: 'COALESCE / IFNULL / NVL',
    category: '条件',
    description: '返回第一个非 NULL 的值，常用于空值兜底',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "COALESCE(v1, v2, ...) / NVL(v, default)", example: "SELECT COALESCE(phone, email, '未知') AS contact FROM dim.users" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "COALESCE(v1, v2, ...)",                   example: "SELECT COALESCE(phone, email, '未知') AS contact FROM dim.users" },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: "COALESCE(v1, v2, ...) / NVL(v, default)", example: "SELECT COALESCE(phone, email, '未知') AS contact FROM dim.users" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "coalesce(v1, v2, ...)",                   example: "SELECT coalesce(phone, email, '未知') AS contact FROM dim.users" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "COALESCE(v1, v2, ...)",                   example: "SELECT COALESCE(phone, email, '未知') AS contact FROM `proj.dim.users`" },
      { dialect: 'mysql',      label: 'MySQL',      syntax: "COALESCE(v1, v2, ...) / IFNULL(v, d)",    example: "SELECT COALESCE(phone, email, '未知') AS contact FROM users" },
    ],
  },
  {
    id: 'case_when',
    name: 'CASE WHEN',
    category: '条件',
    description: '多分支条件，支持搜索式（WHEN condition）和简单式（WHEN value）',
    examples: [
      { dialect: 'hive',      label: 'Hive',      syntax: "CASE WHEN cond1 THEN v1 WHEN cond2 THEN v2 ELSE vn END",
        example: "SELECT\n  CASE\n    WHEN amount >= 1000 THEN '大单'\n    WHEN amount >= 100  THEN '中单'\n    ELSE '小单'\n  END AS order_level\nFROM dwd.orders" },
      { dialect: 'starrocks', label: 'StarRocks', syntax: "CASE WHEN cond1 THEN v1 ELSE vn END",
        example: "SELECT\n  CASE\n    WHEN amount >= 1000 THEN '大单'\n    WHEN amount >= 100  THEN '中单'\n    ELSE '小单'\n  END AS order_level\nFROM dwd.orders" },
      { dialect: 'clickhouse',label: 'ClickHouse',syntax: "CASE WHEN ... / multiIf(cond1, v1, cond2, v2, vn)",
        example: "SELECT multiIf(amount >= 1000, '大单', amount >= 100, '中单', '小单') AS order_level\nFROM dwd.orders" },
    ],
  },
  {
    id: 'nullif',
    name: 'NULLIF',
    category: '条件',
    description: '当两个值相等时返回 NULL，常用于避免除零',
    examples: [
      { dialect: 'hive',      label: 'Hive',      syntax: "NULLIF(v1, v2)", example: "SELECT amount / NULLIF(quantity, 0) AS unit_price FROM dwd.orders" },
      { dialect: 'starrocks', label: 'StarRocks', syntax: "NULLIF(v1, v2)", example: "SELECT amount / NULLIF(quantity, 0) AS unit_price FROM dwd.orders" },
      { dialect: 'spark',     label: 'Spark SQL', syntax: "NULLIF(v1, v2)", example: "SELECT amount / NULLIF(quantity, 0) AS unit_price FROM dwd.orders" },
      { dialect: 'clickhouse',label: 'ClickHouse',syntax: "nullIf(v1, v2)", example: "SELECT amount / nullIf(quantity, 0) AS unit_price FROM dwd.orders" },
      { dialect: 'bigquery',  label: 'BigQuery',  syntax: "NULLIF(v1, v2)", example: "SELECT amount / NULLIF(quantity, 0) AS unit_price FROM `proj.dwd.orders`" },
    ],
  },

  // ── 类型转换 ─────────────────────────────────────────────────────────
  {
    id: 'cast',
    name: 'CAST',
    category: '类型转换',
    description: '强制类型转换，失败时抛出异常',
    examples: [
      { dialect: 'hive',       label: 'Hive',       syntax: "CAST(expr AS type)",      example: "SELECT CAST(amount AS BIGINT), CAST('2024-04-01' AS DATE) FROM dwd.orders" },
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "CAST(expr AS type)",      example: "SELECT CAST(amount AS BIGINT), CAST('2024-04-01' AS DATE) FROM dwd.orders" },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: "CAST(expr AS type)",      example: "SELECT CAST(amount AS BIGINT), CAST('2024-04-01' AS DATE) FROM dwd.orders" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "CAST(expr, 'type') / toInt64(expr)", example: "SELECT toInt64(amount), toDate('2024-04-01') FROM dwd.orders" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "CAST(expr AS type)",      example: "SELECT CAST(amount AS INT64), CAST('2024-04-01' AS DATE) FROM `proj.dwd.orders`" },
      { dialect: 'mysql',      label: 'MySQL',      syntax: "CAST(expr AS type)",      example: "SELECT CAST(amount AS SIGNED), CAST('2024-04-01' AS DATE) FROM orders" },
    ],
  },
  {
    id: 'try_cast',
    name: 'TRY_CAST / safe_cast',
    category: '类型转换',
    description: '安全类型转换，失败返回 NULL 而非报错',
    examples: [
      { dialect: 'starrocks',  label: 'StarRocks',  syntax: "TRY_CAST(expr AS type)", example: "SELECT TRY_CAST(price_str AS DOUBLE) AS price FROM dwd.orders" },
      { dialect: 'spark',      label: 'Spark SQL',  syntax: "TRY_CAST(expr AS type)", example: "SELECT TRY_CAST(price_str AS DOUBLE) AS price FROM dwd.orders" },
      { dialect: 'clickhouse', label: 'ClickHouse', syntax: "accurateCastOrNull(expr, 'type')", example: "SELECT accurateCastOrNull(price_str, 'Float64') AS price FROM dwd.orders" },
      { dialect: 'bigquery',   label: 'BigQuery',   syntax: "SAFE_CAST(expr AS type)", example: "SELECT SAFE_CAST(price_str AS FLOAT64) AS price FROM `proj.dwd.orders`" },
    ],
  },
]

export const FN_CATEGORIES: FnCategory[] = ['聚合', '窗口', '字符串', '日期', '条件', '类型转换', '位图']
