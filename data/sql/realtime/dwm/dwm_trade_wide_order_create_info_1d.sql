/*

CREATE TABLE dwm.`dwm_trade_wide_order_create_info_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `user_id` bigint(20) NOT NULL COMMENT "用户id",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5_key",
  `platform` int(11) NULL COMMENT "手机系统（androidios)",
  `os_version` varchar(65533) NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `sys_language` varchar(65533) NULL COMMENT "系统语言",
  `app_language` varchar(65533) NULL COMMENT "界面语言",
  `country_code` varchar(65533) NULL COMMENT "国家代码",
  `app_version` varchar(65533) NULL COMMENT "app版本号",
  `scene` varchar(65533) NULL COMMENT "场景",
  `product_id` varchar(65533) NULL COMMENT "传入后台该位置的商品id",
  `sku` varchar(65533) NULL COMMENT "传本次创建订单sku_id",
  `short_play_code` bigint(20) NULL COMMENT "传剧关联的id，传入长码short play code",
  `episode` int(11) NULL COMMENT "记录订单弹窗的剧集数值",
  `template_id` varchar(65533) NULL COMMENT "传入当前sku对应的后台sku模板id",
  `order_platform` varchar(65533) NULL COMMENT "服务商 Apple、Google play",
  `sort` varchar(65533) NULL COMMENT "类型  内购：inapp 订阅：subscribe",
  `payment_method` varchar(65533) NULL COMMENT "类型  内购：inapp 订阅：subscribe",
  `lock_begin` varchar(65533) NULL COMMENT "解锁卡点",
  `type` varchar(65533) NULL COMMENT "失败类型",
  `activity_id` bigint(20) NULL COMMENT "活动id",
  `activity_name` varchar(65533) NULL COMMENT "活动名称",
  `h5_address`    varchar(65533) NULL COMMENT "h5链接地址",
  `h5_link_id`    varchar(65533) NULL COMMENT "h5链接id",
  `coupon_id`     varchar(65533) NULL COMMENT "传入后台券的id",
  `reg_tm` datetime NULL COMMENT "注册日期（年月日-时分秒)",
  `reg_days` bigint(20) NULL COMMENT "(事件时间-注册的日期）可以用来判断是否是新老用户",
  `reg_device_id` varchar(65533) NULL COMMENT "设备id",
  `reg_country_code` varchar(65533) NULL COMMENT "国家编码",
  `reg_platform` int(11) NULL COMMENT "平台 1-安卓 2-ios",
  `fst_unlock_sp_id` bigint(20) NULL COMMENT "首次解锁剧id",
  `pay_amt` double NULL COMMENT "支付的金额",
  `order_create_cnt` int(11) NULL COMMENT "订单创建次数",
  `order_create_fail_cnt` int(11) NULL COMMENT "订单创建失败次数",
  `order_create_cancel_cnt` int(11) NULL COMMENT "订单创建取消次数",
  `fst_tm` datetime NULL COMMENT "当天首次创建时间",
  `lst_tm` datetime NULL COMMENT "当天末次创建时间",
  `etl_tm` datetime NULL COMMENT ""
) ENGINE=OLAP
PRIMARY KEY(`dt`, `user_id`, `md5_key`)
COMMENT "用户创建创建订单轻度汇总表包含order_create ,order_create_fail,order_create_cancel 三个事件"
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`) BUCKETS 1




*/


set query_timeout = 900;
SET enable_spill = true;



insert overwrite dwm.`dwm_trade_wide_order_create_info_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---

with order_info as (
      select    a.dt,
                a.user_id,
                a.event_id,
                a.event_name,
                a.server_time,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
                get_json_object(a.event_extra,'$.scene')              as  scene,
                get_json_object(a.event_extra,'$.amount')             as  amount,
                get_json_object(a.event_extra,'$.product_id')         as  product_id,
                get_json_object(a.event_extra,'$.sku')                as  sku,
                get_json_object(a.event_extra,'$.reel_id')            as  short_play_code,
                get_json_object(a.event_extra,'$.episode')            as  episode,
                get_json_object(a.event_extra,'$.template_id')        as  template_id,
                get_json_object(a.event_extra,'$.platform')           as  order_platform,
                get_json_object(a.event_extra,'$.sort')               as  sort,
                get_json_object(a.event_extra,'$.payment_method')     as  payment_method,
                get_json_object(a.event_extra,'$.lock_begin')         as  lock_begin,
                get_json_object(a.event_extra,'$.type')               as  `type`,
                get_json_object(event_extra,'$.activity_id')          as activity_id,
	              get_json_object(event_extra,'$.activity_name')        as activity_name,
                get_json_object(event_extra,'$.h5_address')           as h5_address,
	              get_json_object(event_extra,'$.h5_link_id')           as h5_link_id,
                get_json_object(event_extra,'$.coupon_id')            as coupon_id,
                now() etl_tm
      from (

        select a.dt,
            a.platform,
            a.event_name,
            a.user_id,
            a.event_id,
            a.os_version,
            a.sys_language,
            a.country_code,
            a.app_language,
            a.app_version,
            a.event_extra,
            a.server_time --  数据上报时间
      from dwd.dwd_flow_app_event_all_view  a
      where a.dt='${date_var}'
      and a.event_name in  ('order_show','order_create','order_create_fail','order_create_cancel')
      -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
      qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1

      ) a
)


select
 a.dt,
 a.user_id,
 md5(concat_ws('-',
   a.user_id,a.platform,a.os_version,a.sys_language,a.country_code,a.app_language,a.app_version,a.scene,a.product_id,a.sku,
   a.short_play_code,a.episode,a.template_id,a.order_platform,a.sort,a.payment_method,a.lock_begin,a.`type`,activity_id,activity_name,activity_id,activity_name,h5_address,h5_link_id,coupon_id
)) as md5_key,
 a.platform, a.os_version, a.sys_language, a.app_language, a.country_code, a.app_version,
a.scene
,a.product_id
,a.sku
,a.short_play_code
,a.episode
,a.template_id
,a.order_platform
,a.sort
,a.payment_method
,a.lock_begin
,a.`type`
,a.activity_id
,a.activity_name
,a.h5_address
,a.h5_link_id
,a.coupon_id
,b.create_time reg_tm
,datediff(a.dt,b.create_time) as reg_days
,b.device_id as reg_device_id
,b.country_code as reg_country_code
,b.platform as reg_platform
,b.short_play_id as fst_unlock_sp_id

,sum(case when a.platform = 2 and  version_compare(a.app_version,'1.6.5') <  0   and a.event_name  = 'order_create' then amount 
          when a.platform = 2 and  version_compare(a.app_version,'1.6.5') >= 0   and a.event_name  = 'order_show'   then amount 
          when a.platform = 1 and  event_name = 'order_show' then  amount
          else 0 end)         pay_amt

,sum(case when a.platform = 2 and  version_compare(a.app_version,'1.6.5') <  0   and a.event_name  = 'order_create' then 1 
          when a.platform = 2 and  version_compare(a.app_version,'1.6.5') >= 0   and a.event_name  = 'order_show'   then 1 
          when a.platform = 1 and  event_name = 'order_show' then  1
          else 0 end)         order_create_cnt


,sum(if(event_name = 'order_create_fail',1,0))    order_create_fail_cnt
,sum(if(event_name = 'order_create_cancel',1,0))    order_create_cancel_cnt
,min(server_time) as fst_watch_tm  --  当天首次订单时间
,max(server_time) as lst_watch_tm   -- 当天末次订单时间
,now() as etl_tm
from order_info a
inner join dim.dim_user_account_view b on a.user_id=b.user_id
group by  1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
 ;
