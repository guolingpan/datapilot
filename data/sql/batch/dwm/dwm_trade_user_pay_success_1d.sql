




with  mid_tbl as (
  select    a.dt,
            a.user_id,
            a.event_id,
            a.server_time,
            a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
            u_create_time,
            get_json_object(event_extra,'$.scene') as scene,
            get_json_object(event_extra,'$.resource_bit_id') as resource_bit_id,
            get_json_object(event_extra,'$.activity_id')     as activity_id,
            get_json_object(event_extra,'$.activity_name')   as activity_name,
            cast(get_json_object(event_extra,'$.amount') as double) as amount,
            cast(get_json_object(event_extra,'$.dollar') as double) as dollar,
            cast(get_json_object(event_extra,'$.reel_id') as int)  as short_play_code,
            cast(get_json_object(event_extra,'$.episode') as int)  as episode,
            cast(get_json_object(event_extra,'$.is_first') as int)   as is_first,
            get_json_object(event_extra,'$.platform') as charge_platform,
            get_json_object(event_extra,'$.sku') as sku,
            cast(get_json_object(event_extra,'$.is_main') as int) as is_main,
            cast(get_json_object(event_extra,'$.product_id')  as int)  as product_id,
            cast(get_json_object(event_extra,'$.template_id') as  int)  as template_id,
            get_json_object(event_extra,'$.sort') as sort,
            get_json_object(event_extra,'$.order_no') as order_no,
            get_json_object(event_extra,'$.payment_method') as payment_method,
            get_json_object(event_extra,'$.lock_begin') as lock_begin,
            get_json_object(event_extra,'$.level') as level_num,
            get_json_object(event_extra,'$.level_type') as level_type
  from  (
    select
      *,
       row_number() over(partition by dt,event_id,event_name order by server_time desc,sort_field) rnk
    from dwd.dwd_flow_app_event_all_user  t
    where dt='${date_var}'  and event_name in ('pay_success') and u_device_id is not null
  ) a
  where rnk = 1

)

insert overwrite table dwm.`dwm_trade_user_pay_success_1d`  partition(dt='${date_var}')  -- 表达式分区建表才支持 这种写法---

select
           a.user_id,
           a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
           a.scene,cast(a.resource_bit_id as bigint),activity_id,activity_name,a.short_play_code,a.episode, a.is_first, a.charge_platform, a.sku, a.is_main, a.product_id, a.template_id,
           a.sort, a.order_no, a.payment_method, a.lock_begin,
           a.u_create_time as reg_tm,
           datediff(a.dt,date(a.u_create_time)) as reg_days,
           level_num,
           level_type,
           sum(amount)  as amount,
           count(1) as  pay_cnt,-- 付费次数
           min(server_time) as fst_pay_tm, --  当天首次付费时间
           max(server_time) as lst_pay_tm,   -- 当天末次付费时间
           now() as etl_tm,

           sum(dollar)  as pay_amt
from  mid_tbl a
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27

/*

CREATE TABLE `dwm`.`dwm_trade_user_pay_success_1d_new`(
  `user_id` bigint COMMENT '用户id',
  `platform` bigint COMMENT '手机系统（1:android,2:ios)',
  `os_version` varchar(65533) COMMENT '手机具体的系统版本例如 ios17,ios18等',
  `sys_language` varchar(65533) COMMENT '系统语言',
  `app_language` varchar(65533) COMMENT '界面语言',
  `country_code` varchar(65533) COMMENT '国家代码',
  `app_version` varchar(65533) COMMENT 'app版本号',
  `scene` varchar(65533) COMMENT '场景',
  `resource_bit_id` bigint COMMENT '资源位ID',
  `activity_id` string COMMENT '活动id',
  `activity_name` string COMMENT '活动名称',
  `short_play_code` bigint COMMENT '剧',
  `episode` bigint COMMENT '记录剧集数值：第一集~第99集 -1~99',
  `is_first` bigint COMMENT '用户充值成功后，判断用户历史支付成功订单数，无历史支付成功订单数则算首次，传入值[0：续订，1：首次]',
  `charge_platform` varchar(65533) COMMENT 'Apple、Google play 字段来源 event_extra',
  `sku` varchar(65533) COMMENT 'sku_id',
  `is_main` bigint COMMENT '用户充值成功后，判断用户充值的是否为主推商品，传入值[0：非主推，1：主推商品]',
  `product_id` bigint COMMENT '传入后台该位置的商品id',
  `template_id` bigint COMMENT '传入当前sku对应的后台sku模板id',
  `sort` varchar(65533) COMMENT '内购：inapp , 订阅：subscribe',
  `order_no` varchar(65533) COMMENT '传入此次订单ID(谷歌、apple支付订单编号)，样例：谷歌：GPA.3366-9961-7850-51797、apple：2000000410791861、cms后台：5878349',
  `payment_method` varchar(65533) COMMENT 'Apple、Google play',
  `lock_begin` varchar(65533) COMMENT '该用户该剧的付费卡点集数，即从第X集开始收费。例如某剧该用户的卡点集数是8，那就是不管看哪一集都回传8',
  `reg_tm` string COMMENT '注册日期（年月日-时分秒)',
  `reg_days` bigint COMMENT '注册后到付费天数（针对注册的日期）可以用来判断是否是新老用户',
  `level_num` string COMMENT '实验分组',
  `level_type` string COMMENT '实验名',
  `amount` decimal(20,6) COMMENT '充值金额',
  `pay_cnt` bigint COMMENT '付费次数',
  `fst_tm` string COMMENT '当天首次付费时间',
  `lst_tm` string COMMENT '当天末次付费时间',
  `etl_tm` string COMMENT '清洗时间',
  `pay_amt` decimal(20,6) COMMENT '充值金额(美元)')
COMMENT '用户付费剧集pay_success 轻度汇总表'
PARTITIONED BY (
  `dt` string)
stored as orcfile



*/