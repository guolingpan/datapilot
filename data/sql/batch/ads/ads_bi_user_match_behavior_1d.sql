
/*


CREATE TABLE `ads`.`ads_bi_user_match_behavior_1d`(
  `md5_key` varchar(65533) NOT NULL COMMENT "",
  `user_id`                         string                          comment '',
  `user_type`                       string                          comment '用户类型：0自然流1拉新2卸载重装3:其他',
  `reg_days`                        string                          comment '注册天数',
  `country_code`                    string                          comment '国家地区代码（ISO）',
  `app_language`                    string                          comment 'App 语言',
  `app_version`                     string                          comment '应用版本',
  `platform`                        string                          comment '应用版本',
  `campaign_id`                     string                          comment 'Campaign ID',
  `ad_match_id`                     string                          comment '归因表主键',
  `order_amt`                       decimal(30,6)                   comment '内购金额',
  `order_net_amt`                   decimal(30,6)                   comment '内购净收入',
  `subscription_amt`                decimal(30,6)                   comment '订阅金额',
  `subscription_net_amt`            decimal(30,6)                   comment '订阅净收入',
  `refund_order_amt`                bigint                          comment '内购退款金额 。只需 5那个状态',
  `refund_order_net_amt`            bigint                          comment '内购净退款金额',
  `refund_subscription_amt`         bigint                          comment '订阅退款金额 需 5那个状态',
  `refund_subscription_net_amt`     bigint                          comment '订阅净退款金额',
  `ad_amt`                          decimal(30,6)                   comment '广告收入（原始）',
  `ad_amt_fix`                      decimal(30,6)                   comment '广告收入（修复后，优先使用）',

  `is_order_user`                   bigint                          comment '是否内购用户（当日有内购成功：0 1）',
  `is_subscription_user`            bigint                          comment '是否订阅用户（当日有订阅成功：0 1）',
  `is_ad_user`                      bigint                          comment '当日产生广告收入的用户：0 1 。  有过ad_revenue',
  `is_subscription_refund_user`     bigint                          comment '当日发生订阅退款：0 1 。那个5的状态',
  `is_new_subscription_user`        bigint                          comment '新增用户订阅：0 1（注册当日且是订阅） ',
  `is_new_user`                     bigint                          comment '是否新用户：0 1（注册当日）',
  `is_active_user`                  bigint                          comment '是否活跃（当日有关键行为事件）：0 1 。活跃：三个交互事件',
  `campaign_name`                   string                          comment 'Campaign 名称（原始）',
  `adset_id`                        string                          comment '广告组 ID',
  `ad_id`                           string                          comment '广告 ID',
  `match_time`                      string                          comment '归因时间（东八区）',
  `optimizer_group_id`              bigint                          comment '优化组 ID',
  `optimizer`                       string                          comment '优化师',
  `channel`                         string                          comment '渠道（从 campaign 解析或来源表字段），没有渠道就为 自然',
  `invest`                          string                          comment '投放方式（如 w2a、a2a 等）',
  `short_play_code`                 string                          comment '短剧 ID。 归因的短剧',
  `short_play_name`                 string                          comment '短剧名',
  `short_play_name_alias`           string                          comment '短剧名称（别名）',
  `language_name`                   string                          comment '短剧语言',
  `short_play_type`                 bigint                          comment '1自制2解说3配音翻译4字幕翻译5版权6测试7AI翻译8自制翻译'
  )
COMMENT '用户轻度汇总宽表'
PARTITIONED BY (
  `dt` string)
stored as orcfile

*/





with new_user as (
    select
      coalesce(a.user_id,a.match_id) user_id
      ,datediff(a.dt,b.dt) reg_days
      ,case when a.user_id is not null and a.match_id is     null  then 0
            when a.user_id is not null and a.match_id is not null  then 1
            when a.user_id is     null and a.match_id is not null  then 2
            else 3 end user_type
      ,a.country_code
      ,a.app_language
      ,a.app_version
      ,a.platform
      ,'other' campaign_id
      ,'other' ad_match_id
    from ads.ads_wide_user_create_v3_1d      a
    left join dim.dim_user_account_view      b  on a.user_id = b.user_id
    where a.dt =  '${date_var}'
    group by 1,2,3,4,5,6,7,8,9
)
,active_user as (
    select
      a.user_id
      ,reg_days
      ,case when c.user_id is not null and c.match_id is     null  then 0
            when c.user_id is not null and c.match_id is not null  then 1
            when c.user_id is     null and c.match_id is not null  then 2
            else 3 end user_type
      ,a.country_code
      ,a.app_language
      ,a.app_version
      ,a.platform
      ,'other' campaign_id
      ,'other' ad_match_id
    from dwm.dwm_user_wide_active_1d                  a
    left join ads.ads_wide_user_create_v3_1d          c  on a.user_id = coalesce(c.user_id,c.match_id) and c.dt = '${date_var}'
    where a.dt =  '${date_var}' and  event_name in ('interactive','active','active_user')
    group by 1,2,3,4,5,6,7,8,9
)


,user_info as (
  select
     coalesce(a.user_id     ,b.user_id   ) user_id
    ,coalesce(a.reg_days    ,b.reg_days   ) reg_days
    ,coalesce(a.user_type   ,b.user_type   ) user_type
    ,coalesce(a.country_code,b.country_code) country_code
    ,coalesce(a.app_language,b.app_language) app_language
    ,coalesce(a.app_version ,b.app_version ) app_version
    ,coalesce(a.platform    ,b.platform    ) platform
    ,coalesce(a.campaign_id ,b.campaign_id ) campaign_id
    ,coalesce(a.ad_match_id ,b.ad_match_id ) ad_match_id
    ,max(if(a.user_id is not null ,1,0))     is_new_user
    ,max(if(b.user_id is not null ,1,0))     is_active_user
  from new_user         a
  full join active_user b on a.user_id =  b.user_id and  a.reg_days =  b.reg_days and  a.user_type =  b.user_type and  a.country_code = b.country_code and a.app_language = b.app_language and a.app_version = b.app_version and a.platform = b.platform and a.campaign_id = b.campaign_id and a.ad_match_id =  b.ad_match_id
  group by 1,2,3,4,5,6,7,8,9
)




,pay_info as (
  select
      a.user_id
      ,datediff(a.dt,b.dt) reg_days
      ,case when c.user_id is not null and c.match_id is     null  then 0
            when c.user_id is not null and c.match_id is not null  then 1
            when c.user_id is     null and c.match_id is not null  then 2
            else 3 end user_type
      ,a.country_code
      ,a.app_language
      ,a.app_version
      ,a.platform
      ,a.campaign_id
      ,a.ad_match_id
      ,sum(order_amt)                        order_amt
      ,sum(order_net_amt)                    order_net_amt
      ,sum(subscription_amt)                 subscription_amt
      ,sum(subscription_net_amt)             subscription_net_amt
      ,sum(new_user_subscription_amt)        new_user_subscription_amt
      ,sum(refund_order_amt)                 refund_order_amt
      ,sum(refund_order_net_amt)             refund_order_net_amt
      ,sum(refund_subscription_amt)          refund_subscription_amt
      ,sum(refund_subscription_net_amt)      refund_subscription_net_amt
      ,sum(ad_amt)                           ad_amt
      ,sum(ad_amt_fix)                       ad_amt_fix
      ,sum(ad_cnt)                           ad_cnt

      ,max(is_order_user)                    is_order_user
      ,max(is_subscription_user)             is_subscription_user
      ,max(is_ad_user)                       is_ad_user
      ,max(is_subscription_refund_user)      is_subscription_refund_user
      ,max(is_new_subscription_user)         is_new_subscription_user


      from  ads.`ads_wide_user_order_subscrible_ad_1d`  a
      left join dim.dim_user_account_view               b  on a.user_id = b.user_id
      left join ads.ads_wide_user_create_v3_1d          c  on a.user_id = coalesce(c.user_id,c.match_id) and c.dt = '${date_var}'
      where a.dt =  '${date_var}'
      group by 1,2,3,4,5,6,7,8,9
)


insert overwrite table `ads`.`ads_bi_user_match_behavior_1d` partition(dt = '${date_var}')

select
  md5(concat_ws('-',t.`user_id`, t.`user_type`, t.`reg_days`, t.`country_code`, t.`app_language`, t.`app_version`, t.`platform`, t.`campaign_id`, t.`ad_match_id`))
  ,t.*
  ,adm.cp_campaign_name    campaign_name
  ,adm.adset_id
  ,adm.ad_id
  ,adm.create_time match_time
  ,adm.cp_optimizer_group_id as optimizer_group_id
  ,adm.cp_optimizer        optimizer
  ,adm.cp_channel          channel
  ,adm.cp_invest           invest
  ,adm.short_play_code
  ,s.short_play_name
  ,s.short_play_name_alias
  ,array_join(s.language_name,',')
  ,s.short_play_type
from (
    select
     coalesce(a.user_id     ,b.user_id     , 'other' ) user_id
    ,coalesce(a.reg_days    ,b.reg_days    , 'other' ) reg_days
    ,coalesce(a.user_type   ,b.user_type   , 'other' ) user_type
    ,coalesce(a.country_code,b.country_code, 'other' ) country_code
    ,coalesce(a.app_language,b.app_language, 'other' ) app_language
    ,coalesce(a.app_version ,b.app_version , 'other' ) app_version
    ,coalesce(a.platform    ,b.platform    , 'other' ) platform
    ,coalesce(a.campaign_id ,b.campaign_id , 'other' ) campaign_id
    ,coalesce(a.ad_match_id ,b.ad_match_id , 'other' ) ad_match_id

    ,max(a.order_amt)                        order_amt
    ,max(a.order_net_amt)                    order_net_amt
    ,max(a.subscription_amt)                 subscription_amt
    ,max(a.subscription_net_amt)             subscription_net_amt
    ,max(a.refund_order_amt)                 refund_order_amt
    ,max(a.refund_order_net_amt)             refund_order_net_amt
    ,max(a.refund_subscription_amt)          refund_subscription_amt
    ,max(a.refund_subscription_net_amt)      refund_subscription_net_amt
    ,max(a.ad_amt)                           ad_amt
    ,max(a.ad_amt_fix)                       ad_amt_fix

    ,coalesce(max(a.is_order_user),0)                    is_order_user
    ,coalesce(max(a.is_subscription_user),0)             is_subscription_user
    ,coalesce(max(a.is_ad_user),0)                       is_ad_user
    ,coalesce(max(a.is_subscription_refund_user),0)      is_subscription_refund_user
    ,coalesce(max(a.is_new_subscription_user),0)         is_new_subscription_user

    ,coalesce(max(b.is_new_user)   ,0)                   is_new_user
    ,coalesce(max(b.is_active_user),0)                   is_active_user

    from  pay_info                                    a
    full join  user_info                              b on a.user_id =  b.user_id and  a.reg_days =  b.reg_days and  a.user_type =  b.user_type and  a.country_code = b.country_code and a.app_language = b.app_language and a.app_version = b.app_version and a.platform = b.platform and a.campaign_id = b.campaign_id and a.ad_match_id =  b.ad_match_id
    group by 1,2,3,4,5,6,7,8,9
) t
left join dwd.dwd_ad_bs_ad_match_view      adm       on t.ad_match_id = adm.id
left join dim.dim_short_play_id_info       s         on adm.short_play_code = s.short_play_code
