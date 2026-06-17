 
  insert overwrite  ads.`ads_bi_create_third_pay_data_1d`   partition(dt='${date_var}')

with third_party_payment_pay_now_click as (-- 要先去重
    select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,app_language,
           country_code,app_version
    from(
        select dt,event_id,event_name,user_id,event_extra,server_time,platform,os_version,sys_language,
               app_language,country_code,app_version,
               row_number() over(partition by dt,event_id,event_name order by server_time desc) rn
        from dwd.dwd_flow_app_event_all_view
        where dt='${date_var}'and event_name in('third_party_payment_pay_now_click')
            and user_id is not null
    ) a1
    where rn=1
)
	
	   select a.dt,a.country_code,a.app_language,a.platform,
      if(a.dt=to_date(b.create_time) ,1,2) as user_type ,
      a.order_type,--  订单类型
      a.product_type, -- 支付类型,内购 or 订阅
      if(a.product_type='inapp',a.product_id,c.product_id) as product_id,
        if(a.product_type='inapp',a.product_name,c.product_name) as product_name,
        count(distinct a.user_id) as create_pay_unt,-- 创建订单人数
        count(distinct c.user_id) as  pay_unt,
        ifnull(sum(c.pay_cnt),0) as pay_cnt,
        ifnull(sum(c.pay_amt),0) as pay_amt,
        now() as etl_tm
      from (      
            select 
            dt,user_id,country_code,app_language,platform,
             cast(parse_json(event_extra) -> 'platform' as string ) as order_type,
             cast(parse_json(event_extra) -> 'product_type' as string ) as product_type,
                cast(parse_json(event_extra) -> 'product_id' as string ) as product_id,
             cast(parse_json(event_extra) -> 'sku' as string ) as product_name,
             count(1) create_pay_cnt
                from third_party_payment_pay_now_click  where dt='${date_var}'  group by  1,2,3,4,5,6,7,8,9    ) a  
             left join 
             dim.dim_user_account_view b on a.user_id=b.user_id 
       left join 
       -- --------内购数据 ----------
 ( select dt,user_id, null as product_id,'inapp' as product_type, null  as product_name,sum(pay_cnt)  pay_cnt ,sum(pay_amt) as pay_amt  from dwm.dwm_trade_user_order_1d where dt='${date_var}'  
group by 1,2,3,4,5
  union all 
--   获取订阅数据
select a.dt,a.user_id,a.product_id ,'subscription' as product_type,b.sku_id as product_name,sum(a.pay_cnt) as pay_cnt,sum(pay_amt) as pay_amt
  from dwm.dwm_trade_user_subscribe_1d a 
  left join  dim.dim_sub_product_info_view b 
on a.product_id=b.product_id  
where dt='${date_var}'  group by 1,2,3,4,5  
 )  c on a.dt=c.dt and a.user_id=c.user_id  and a.product_type=c.product_type
    group by  1,2,3,4,5,6,7,8,9
    
    
    
     