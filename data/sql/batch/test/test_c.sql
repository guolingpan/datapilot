


with order_ss as 
(SELECT a.dt,
a.user_id
FROM   test.dwm_trade_user_order_1d a  -- 视图
where dt= '${date_var}' )


insert overwrite  table test.`test_c` 
SELECT a.dt,
a.user_id,
b.user_id 
FROM  order_ss a  
LEFT JOIN 
 dim.dim_user_account_view b 
 ON a.user_id = b.user_id  and b.dt='${date_var}' 
where  a.dt='${date_var}' 
;

/*
insert overwrite  table test.`test_c` 
SELECT a.id,a.`data` as b,b.`data` as c 
FROM test.test_a  a 
LEFT JOIN 
test.test_b b ON a.id = b.id;

*/