
/*

CREATE TABLE dwm.dwm_csum_user_bonus_record_1d(
  `user_id` bigint COMMENT '用户id',
  `platform` bigint COMMENT '平台1 安卓 ,2 ios',
  `country_code` varchar(200) COMMENT '国家地区编码',
  `language_code` varchar(200) COMMENT '语言',
  `source` bigint COMMENT '金币来源 1 看广告 2签到 3充值 4.看剧减少金币',
  `drama_id` bigint COMMENT '剧集id',
  `short_play_id` bigint COMMENT '剧id',
  `short_play_code` bigint COMMENT '剧code',
  `is_add` bigint COMMENT '1 增加金币 2减少金币',
  `del_flag` bigint COMMENT '删除标志： 0否1是',
  `expiry_handle` bigint COMMENT '',
  `reg_tm` string COMMENT '注册日期（年月日-时分秒)',
  `reg_days` bigint COMMENT '(事件时间-注册的日期）可以用来判断是否是新老用户',
  `reg_device_id` varchar(65533) COMMENT '设备id',
  `reg_country_code` varchar(65533) COMMENT '国家编码',
  `reg_platform` bigint COMMENT '平台 1-安卓 2-ios',
  `fst_unlock_sp_id` bigint COMMENT '首次解锁剧id',
  `record_cnt` bigint COMMENT '',
  `coin_amt` bigint COMMENT 'coin增加或者减少的值',
  `coin_cnt` bigint COMMENT 'coin增加或者减少的次数',
  `boin_amt` bigint COMMENT 'boin增加或者减少的值',
  `boin_cnt` bigint COMMENT 'boin增加或者减少的次数',
  `fst_tm` string COMMENT '推送首次展示时间',
  `lst_tm` string COMMENT '推送末次展示时间',
  `etl_tm` string COMMENT '')
COMMENT '金币消耗表'
PARTITIONED BY (
  `dt` string)



*/

insert overwrite dwm.dwm_csum_user_bonus_record_1d partition(dt = '${date_var}')

select
       user_id,
      platform,country_code,language_code,source,drama_id,short_play_id,short_play_code,is_add,del_flag,expiry_handle,
      reg_tm,reg_days,reg_device_id,reg_country_code,reg_platform ,
      fst_unlock_sp_id,record_cnt,coin_amt,coin_cnt,boin_amt,boin_cnt,fst_tm,lst_tm ,
      now()
from(

    select a.user_id,b.platform,a.country_code,a.language_code,a.source,business_id drama_id ,c.short_play_id,c.short_play_code,
          a.is_add,
          a.del_flag,
          a.expiry_handle,
          a.version,
           b.create_time as reg_tm,
           datediff(a.create_time,b.create_time) as reg_days,
           b.device_id as reg_device_id,
           b.country_code as reg_country_code,
           b.platform as reg_platform,
           b.short_play_id as fst_unlock_sp_id,

           count(order_no) as record_cnt,
           sum(if(gold_type = 1,a.bonus,0)) as  coin_amt,
           count(if(gold_type = 1,1,NULL)) as  coin_cnt,
           sum(if(gold_type = 2,a.bonus,0)) as  boin_amt,
           count(if(gold_type = 2,1,NULL)) as  boin_cnt,
           min(a.create_time) as fst_tm,
           max(a.create_time) as lst_tm
    from dwd.dwd_grant_bs_bonus_record_view a
    left join dim.dim_user_account_view b on a.user_id=b.user_id
    left join dim.dim_short_play_drama_info_view c on a.business_id = c.drama_id
    where date(a.create_time) ='${date_var}'
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18


)t1;