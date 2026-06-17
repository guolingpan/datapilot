insert overwrite ads.ads_cms_payment_statistics partition (dt='${date_var}')
with third_pay_event as (-- 要先去重
    select a1.dt,a1.ifnull(country_code,'') as country_code,
           coalesce(d1.dict_value,a1.order_type,'') as order_type,
           ifnull(a1.payment_method,'') as payment_type,
           count(if(a1.event_name='third_party_payment_page_request',1,null)) as product_page_views,
           count(if(event_name='third_party_payment_page_show',1,null)) as page_display_completed,
           count(if(event_name='third_party_payment_pay_now_click',1,null)) as buy_button_clicks
    from(
        select dt,event_id,event_name,user_id,country_code,
               ifnull(cast(parse_json(event_extra) -> 'platform' as string),'') as order_type,
               cast(parse_json(event_extra) -> 'payment_method' as string) as payment_method,
               row_number() over(partition by dt,event_id,event_name,user_id order by server_time desc) rn
        from dwd.dwd_flow_app_event_all_view
        where dt='${date_var}' and event_name in ('third_party_payment_page_request','third_party_payment_page_show','third_party_payment_pay_now_click')
             and user_id is not null
    ) a1
    left join(
        select lower(dict_label) as dict_label,max(dict_value) as dict_value
        from dim.dim_sys_dict_data_view
        where dict_type='third_pay_order_type'
        group by 1
    )d1 on lower(a1.order_type)=d1.dict_label
    where rn=1
    group by 1,2,3,4
),payment_requests as (
    -- 请求数
    select '${date_var}' as dt,ifnull(order_country_code,'') as country_code,ifnull(order_type,'') as order_type,ifnull(payment_type,'') as payment_type,
           count(1) as payment_requests
    from dwd.dwd_trade_third_pay_order_view
    where create_time>='${date_var}' and create_time<date_add('${date_var}',interval 1 day)
    group by 1,2,3,4
),refuse as(
    -- 拒付
    select '${date_var}' as dt,ifnull(order_country_code,'') as country_code,ifnull(order_type,'') as order_type,ifnull(payment_type,'') as payment_type,
           sum(if(datediff('${date_var}',date(dispute_time))=0 and dispute_status >0 and order_status in(2,3,8,4,5),dollar,0)) refuse_amount,
           count(if(datediff('${date_var}',date(dispute_time))=0 and dispute_status >0 and order_status in(2,3,8,4,5),1,null)) refuse_count,
           count(if(datediff('${date_var}',date(dispute_time))<=30 and dispute_status >0 and order_status in(2,3,8,4,5),1,null)) refuse_count_30d
    from dwd.dwd_trade_third_pay_order_view
    where dispute_time>=date_sub('${date_var}',interval 30 day) and dispute_time<date_add('${date_var}',interval 1 day)
    group by 1,2,3,4
),fraud as (
    -- 欺诈
    select '${date_var}' as dt,ifnull(order_country_code,'') as country_code,ifnull(order_type,'') as order_type,ifnull(payment_type,'') as payment_type,
           sum(if(datediff('${date_var}',date(fraud_time))=0 and fraud_status = 1 and order_status in(2,3,8,4,5),dollar,0)) fraud_amount,
           count(if(datediff('${date_var}',date(fraud_time))=0 and fraud_status = 1 and order_status in(2,3,8,4,5),1,null)) fraud_count,
           sum(if(datediff('${date_var}',date(fraud_time))<=30 and fraud_status = 1 and order_status in(2,3,8,4,5),dollar,0)) fraud_amount_30d
    from dwd.dwd_trade_third_pay_order_view
    where fraud_time>=date_sub('${date_var}',interval 30 day) and fraud_time<date_add('${date_var}',interval 1 day)
    group by 1,2,3,4
),third_pay as (
    select '${date_var}' as dt,
           ifnull(third.order_type,'') as order_type,
           ifnull(third.payment_type,'') as payment_type,
           ifnull(third.order_country_code,'') as country,
           sum(if(datediff('${date_var}',pay.dt)=0 and pay.type=2 and pay.first_subscription=1,pay.pay_amt,0)) as first_sub_amount,
           sum(if(datediff('${date_var}',pay.dt)=0 and pay.type=2 and pay.first_subscription=2,pay.pay_amt,0)) as renew_sub_amount,
           sum(if(datediff('${date_var}',pay.dt)=0,pay.pay_amt,0)) as total_pay_amount,
           sum(if(datediff('${date_var}',pay.dt)=0,pay.pay_amt_net,0)) as total_pay_amount_net,
           sum(if(datediff('${date_var}',pay.dt)=0 and pay.type=1,pay.pay_amt,0)) as in_app_purchase_amount,
           sum(if(datediff('${date_var}',pay.dt)=0 and pay.type=1,pay.pay_amt_net,0)) as in_app_purchase_amount_net,
           sum(if(datediff('${date_var}',pay.dt)=0 and pay.type=2,pay.pay_amt,0)) as subscription_amount,
           sum(if(datediff('${date_var}',pay.dt)=0 and pay.type=2,pay.pay_amt_net,0)) as subscription_amount_net,
           sum(if(datediff('${date_var}',pay.dt)=0 and pay.order_status=5,pay.pay_amt,0)) as refund_amount,
           count(if(datediff('${date_var}',pay.dt)=0 and pay.order_status!=5,1,null)) as successful_payments,
           count(if(datediff('${date_var}',pay.dt)=0 and pay.type=2 and pay.first_subscription=1,1,null)) as first_sub_count,
           count(if(datediff('${date_var}',pay.dt)=0 and pay.type=2 and pay.first_subscription=2,1,null)) as renew_sub_count,
           count(if(datediff('${date_var}',pay.dt)=0 and pay.order_status=5,1,null)) as refund_count,
           count(if(datediff('${date_var}',pay.dt)<=30 and pay.order_status!=5,1,null)) as successful_payments_30d,
           sum(if(datediff('${date_var}',pay.dt)<=30,pay.pay_amt,0)) as successful_pay_amt_30d
    from dwd.dwd_trade_third_pay_order_view third
    join(
        select dt,1 as type,if(ends_with(order_no, '-refund'),left(order_no, length(order_no) - length('-refund')),order_no) as order_no,
               order_status,user_id,0 as first_subscription,dollar as pay_amt,ifnull(real_dollar_net,dollar*0.85) as pay_amt_net -- 后面新增的字段，历史数据要*0.85
        from dwd.dwd_trade_bs_order_view
        where dt>=date_sub('${date_var}',interval 30 day ) and dt<='${date_var}' and order_status in(2,5)
        union all
        select dt,2 as type,if(ends_with(order_no, '-refund'),left(order_no, length(order_no) - length('-refund')),order_no) as order_no,
               status as order_status,user_id,first_subscription,real_dollar as pay_amt,real_dollar_net as pay_amt_net
        from dwd.dwd_trade_subscription_user_view
        where dt>=date_sub('${date_var}',interval 30 day ) and dt<='${date_var}' and status in(1,2,5)
    ) pay on third.order_no=pay.order_no
    group by 1,2,3,4
)
select dt,md5(concat('_',order_type,payment_type,country)) as md5_key,
       order_type,payment_type,country,
       ifnull(first_sub_amount,0) as first_sub_amount,
       ifnull(renew_sub_amount,0) as renew_sub_amount,
       ifnull(total_pay_amount,0) as total_pay_amount,
       ifnull(total_pay_amount_net,0) as total_pay_amount_net,
       ifnull(in_app_purchase_amount,0) as in_app_purchase_amount,
       ifnull(in_app_purchase_amount_net,0) as in_app_purchase_amount_net,
       ifnull(subscription_amount,0) as subscription_amount,
       ifnull(subscription_amount_net,0) as subscription_amount_net,
       ifnull(refuse_amount,0) as refuse_amount,
       ifnull(refund_amount,0) as refund_amount,
       ifnull(fraud_amount,0) as fraud_amount,
       ifnull(product_page_views,0) as product_page_views,
       ifnull(page_display_completed,0) as page_display_completed,
       ifnull(buy_button_clicks,0) as buy_button_clicks,
       ifnull(payment_requests,0) as payment_requests,
       ifnull(successful_payments,0) as successful_payments,
       ifnull(first_sub_count,0) as first_sub_count,
       ifnull(renew_sub_count,0) as renew_sub_count,
       ifnull(refuse_count,0) as refuse_count,
       ifnull(refund_count,0) as refund_count,
       ifnull(fraud_count,0) as fraud_count,
       ifnull(successful_payments_30d,0) as successful_payments_30d,
       ifnull(successful_pay_amt_30d,0) as successful_pay_amt_30d,
       ifnull(fraud_amount_30d,0) as fraud_amount_30d,
       ifnull(refuse_count_30d,0) as refuse_count_30d,
       now() as etl_tm
from(
    select coalesce(tp.dt,tpe.dt,pr.dt,re.dt,fr.dt) as dt,
           coalesce(tp.order_type,tpe.order_type,pr.order_type,re.order_type,fr.order_type) as order_type,
           coalesce(tp.payment_type,tpe.payment_type,pr.payment_type,re.payment_type,fr.payment_type) as payment_type,
           coalesce(tp.country,tpe.country_code,pr.country_code,re.country_code,fr.country_code) as country,
           max(first_sub_amount) as first_sub_amount,
           max(renew_sub_amount) as renew_sub_amount,
           max(total_pay_amount) as total_pay_amount,
           max(total_pay_amount_net) as total_pay_amount_net,
           max(in_app_purchase_amount) as in_app_purchase_amount,
           max(in_app_purchase_amount_net) as in_app_purchase_amount_net,
           max(subscription_amount) as subscription_amount,
           max(subscription_amount_net) as subscription_amount_net,
           max(refuse_amount) as refuse_amount,
           max(refund_amount) as refund_amount,
           max(fraud_amount) as fraud_amount,
           max(product_page_views) as product_page_views,
           max(page_display_completed) as page_display_completed,
           max(buy_button_clicks) as buy_button_clicks,
           max(payment_requests) as payment_requests,
           max(successful_payments) as successful_payments,
           max(first_sub_count) as first_sub_count,
           max(renew_sub_count) as renew_sub_count,
           max(refuse_count) as refuse_count,
           max(refund_count) as refund_count,
           max(fraud_count) as fraud_count,
           max(successful_payments_30d) as successful_payments_30d,
           max(successful_pay_amt_30d) as successful_pay_amt_30d,
           max(fraud_amount_30d) as fraud_amount_30d,
           max(refuse_count_30d) as refuse_count_30d
    from third_pay tp
    full join third_pay_event tpe on tp.dt=tpe.dt and tp.country=tpe.country_code and tp.order_type =tpe.order_type and tp.payment_type=tpe.payment_type
    full join payment_requests pr on tp.dt=pr.dt and tp.country=pr.country_code and tp.order_type =pr.order_type and tp.payment_type=pr.payment_type
    full join refuse re on tp.dt=re.dt and tp.country=re.country_code and tp.order_type =re.order_type and tp.payment_type=re.payment_type
    full join fraud fr on tp.dt=fr.dt and tp.country=fr.country_code and tp.order_type =fr.order_type and tp.payment_type=fr.payment_type
    group by 1,2,3,4
)t1;