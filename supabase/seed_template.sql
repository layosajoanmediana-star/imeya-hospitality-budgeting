-- Run after creating an organization and profile. Replace the organization UUID below.
-- INSERT INTO public.organizations(id,name) VALUES ('YOUR-ORG-UUID','IMEYA Hospitality');
-- INSERT INTO public.sbu_units(organization_id,sbu_code,sbu_name,business_type) VALUES
-- ('YOUR-ORG-UUID','SBU-001','Apo View Hotel','HOTEL'),
-- ('YOUR-ORG-UUID','SBU-002','Central Commissary','COMMISSARY'),
-- ('YOUR-ORG-UUID','SBU-003','Express Laundry','LAUNDRY'),
-- ('YOUR-ORG-UUID','SBU-004','Metro Dormtel','DORMTEL'),
-- ('YOUR-ORG-UUID','SBU-005','IMEYA Restaurant','RESTAURANT'),
-- ('YOUR-ORG-UUID','SBU-006','IMEYA Cafe','CAFE');
-- COA starter examples only. Replace/extend with approved official GL mapping.
insert into public.chart_of_accounts(account_code,account_name,category,usali_group) values
('4000','Rooms Revenue','REVENUE','ROOMS'),('4100','Food & Beverage Revenue','REVENUE','F&B'),('4200','Banquet & Events Revenue','REVENUE','BANQUET'),('4300','Laundry Revenue','REVENUE','LAUNDRY'),('4400','Commissary / Retail Revenue','REVENUE','OTHER_OPERATED_DEPARTMENTS'),('5000','Cost of Sales','COS','DEPARTMENTAL'),('6000','Direct Labor & Benefits','DIRECT_OPEX','DEPARTMENTAL'),('6100','Operating Supplies','DIRECT_OPEX','DEPARTMENTAL'),('6200','Department Utilities','DIRECT_OPEX','DEPARTMENTAL'),('7000','Administrative & General','UNDISTRIBUTED','A&G'),('7100','Information Technology','UNDISTRIBUTED','IT'),('7200','Sales & Marketing','UNDISTRIBUTED','SALES_MARKETING'),('7300','Property Operation & Maintenance','UNDISTRIBUTED','POM'),('7400','Energy & Utilities','UNDISTRIBUTED','ENERGY'),('8000','Rent, Insurance & Property Taxes','FIXED','FIXED_CHARGES'),('8100','Management Fees & Interest','NONOP','NON_OPERATING'),('8200','Depreciation & Amortization','FIXED','D&A')
on conflict(account_code) do nothing;
