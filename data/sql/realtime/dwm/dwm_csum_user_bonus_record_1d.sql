

set query_timeout = 900;
SET enable_spill = true;



insert overwrite dwm.dwm_csum_user_bonus_record_1d partition(dt = '${date_var}')



select '${date_var}' dt,
       user_id,
       md5(concat_ws('_', platform,country_code,language_code,source,drama_id,short_play_id,short_play_code,is_add,del_flag,expiry_handle,version,
      reg_tm,reg_days,reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id)) as md5_key,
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