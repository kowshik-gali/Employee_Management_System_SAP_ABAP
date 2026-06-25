@EndUserText.label : 'Employee Salary Details Table'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #ALLOWED
define table zemp_salary {
  key mandt   : mandt not null;
  @AbapCatalog.foreignKey.label : 'Employee FK'
  @AbapCatalog.foreignKey.keyType : #KEY
  @AbapCatalog.foreignKey.screenCheck : true
  key emp_id  : zde_emp_id not null
    with foreign key [1,1] zemp_master
      where mandt = zemp_salary.mandt
        and emp_id = zemp_salary.emp_id;
  curr_code   : waers;
  @Semantics.amount.currencyCode : 'zemp_salary.curr_code'
  basic_pay   : zde_basic_pay;
  @Semantics.amount.currencyCode : 'zemp_salary.curr_code'
  allowances  : zde_allowances;
  @Semantics.amount.currencyCode : 'zemp_salary.curr_code'
  deductions  : zde_deductions;
  @Semantics.amount.currencyCode : 'zemp_salary.curr_code'
  net_salary  : zde_net_salary;
  last_calc_on: sytatum;
}
