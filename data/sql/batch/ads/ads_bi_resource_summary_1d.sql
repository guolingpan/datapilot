


insert overwrite table  ads.`ads_bi_resource_summary_1d` partition(dt= '${date_var}')

with show_all as (
    select
         a.app_language
        ,a.platform
        ,a.scene
        ,a.country_code
        ,a.resource_bit_id
        ,ifnull(a.activity_id,b.activity_id)                                           activity_id  
        ,ifnull(a.activity_name,b.activity_name)                                       activity_name  
        ,default.bitmap_agg(if(event_name = 'bf_act_entry_show_all', a.user_id,null))  as show_unt
        ,sum(if(event_name = 'bf_act_entry_show_all', show_click_cnt,null))            as show_pv

        ,default.bitmap_agg(if(event_name = 'bf_act_entry_click_all', a.user_id,null)) as click_unt
        ,sum(if(event_name = 'bf_act_entry_click_all', show_click_cnt,null))           as click_pv
    from dwm.dwm_market_user_bf_act_entry_show_click_all_1d   a
    left join dim.dim_mg_resource_recommend_view              b   on a.resource_bit_id = b.id
    where dt =  '${date_var}' and a.event_name in  ('bf_act_entry_show_all','bf_act_entry_click_all')
    group by 1,2,3,4,5,6,7
)
,pay_success as (
    select 
        a.app_language
        ,a.platform
        ,a.scene
        ,a.country_code
        ,a.resource_bit_id
        ,ifnull(a.activity_id,b.activity_id)                                           activity_id  
        ,ifnull(a.activity_name,b.activity_name)                                       activity_name  
        ,default.bitmap_agg(a.user_id)   pay_unt
        ,sum(a.pay_amt)                   amount
    from dwm.`dwm_trade_user_pay_success_1d`                  a
    left join dim.dim_mg_resource_recommend_view              b   on a.resource_bit_id = b.id
    where dt =  '${date_var}' and a.activity_id <> ''
    group by 1,2,3,4,5,6,7
)







select
    md5(concat_ws('-',app_language,platform,platform,country_code,resource_bit_id,activity_id,activity_name)) md5_key
    ,CASE WHEN country_code IN ('US','GB','DE','FR','CA','IT','AE','IE','AU','BE','PL','DK','NL','QA','KW','LI','LU','MC','NO','PT','SE','CH','ES','SG','NZ','CL') THEN 'T1-A'
          WHEN country_code IN ('DZ','OM','AT','BH','PR','CR','RO','PE','SA','MO') THEN 'T1-B'
          WHEN country_code IN ('EC','MY','ZA','JP','IL')                          THEN 'T1-C'
          WHEN country_code IN ('CO','MX')                                         THEN 'T1-MX'
          WHEN country_code IN ('KP','KR')                                         THEN 'T1-KR'
          WHEN country_code IN ('PH','BR','VN','TH','AR','EG','AO','BJ','GQ','TL','TG','DO','CV','HT','GN','GW','GA','KM','LB','LY','RW','MR','MA','MZ','SN','SD','SO','TN','CI','SY','YE','IQ','ID','JO','TD','TW','HK')   THEN 'T2'
          WHEN country_code IN ('BF','BI','CG','CD','CM','KE','MG','NE','NG','ST','TZ','VE','JM','IR','IN','CF')    THEN 'T3'
           ELSE 'Other默认' END AS country_level
    ,*
from (

    select 
    coalesce(a.app_language,b.app_language)    app_language
   ,coalesce(a.platform    ,b.platform)        platform
   ,coalesce(a.scene       ,b.scene)           scene
   ,coalesce(a.country_code  ,b.country_code)           country_code
   ,coalesce(a.resource_bit_id  ,b.resource_bit_id)           resource_bit_id
   ,coalesce(a.activity_id  ,b.activity_id)           activity_id
   ,coalesce(a.activity_name  ,b.activity_name)           activity_name
   ,bitmap_union(a.show_unt)   show_unt
   ,max(a.show_pv)             show_pv
   ,bitmap_union(a.click_unt)  click_unt
   ,max(a.click_pv)            click_pv
   ,bitmap_union(b.pay_unt)    pay_unt
   ,max(b.amount)              amount 

from show_all  a 
full join  pay_success  b on  a.app_language = b.app_language and a.platform = b.platform and a.country_code = b.country_code 
                              and a.resource_bit_id = b.resource_bit_id and a.activity_id = b.activity_id and a.activity_name = b.activity_name
group by 1,2,3,4,5,6,7
)  t

