# SAP ABAP Project: Employee Management System (EMS)
## Phase 2: Data Dictionary (DDIC) Objects & Technical Definitions

**Target Release:** SAP NetWeaver 7.5 / SAP S/4HANA  
**Author:** Senior SAP ABAP Consultant  
**Transactions Used:** `SE11` (DDIC Maintenance), `SE91` (Message Maintenance), ADT (Eclipse)  

---

## 1. Domains (`SE11`)

Domains define the technical attributes of a field, such as data type, length, value ranges, and output conversion routines.

### 1.1. `ZDOM_EMP_ID`
* **Short Description:** Domain for Employee ID
* **Data Type:** `NUMC` (Numeric text)
* **Length:** 8
* **Decimal Places:** 0
* **Output Length:** 8
* **Conversion Routine:** None

### 1.2. `ZDOM_DEPT_ID`
* **Short Description:** Domain for Department ID
* **Data Type:** `CHAR` (Character string)
* **Length:** 4
* **Decimal Places:** 0
* **Output Length:** 4
* **Case Sense:** Upper Case Only
* **Value Table:** `ZEMP_DEPT`

### 1.3. `ZDOM_STATUS`
* **Short Description:** Domain for Employee Active Status
* **Data Type:** `CHAR` (Character string)
* **Length:** 1
* **Decimal Places:** 0
* **Value Range (Fixed Values):**
  * `A`: Active
  * `I`: Inactive / Terminated
  * `S`: Suspended

### 1.4. `ZDOM_AMOUNT`
* **Short Description:** Domain for Salary & Currency Amounts
* **Data Type:** `CURR` (Currency field, dependent on `CUKY`)
* **Length:** 15
* **Decimal Places:** 2
* **Output Length:** 20

---

## 2. Data Elements (`SE11`)

Data elements provide the semantic context, including field labels (for screen presentation) and documentation, linking directly to Domains or built-in types.

| Data Element | Domain / Built-in Type | Field Label (Short) | Field Label (Medium) | Field Label (Long) | Heading |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`ZDE_EMP_ID`** | `ZDOM_EMP_ID` | Emp ID | Employee ID | Employee Identifier | Employee ID |
| **`ZDE_DEPT_ID`** | `ZDOM_DEPT_ID` | Dept | Department ID | Department Code | Dept ID |
| **`ZDE_STATUS`** | `ZDOM_STATUS` | Status | Emp Status | Employee Status | Status |
| **`ZDE_FIRSTNAME`** | `CHAR40` (Built-in) | First Name | First Name | Employee First Name | First Name |
| **`ZDE_LASTNAME`** | `CHAR40` (Built-in) | Last Name | Last Name | Employee Last Name | Last Name |
| **`ZDE_DOB`** | `DATS` (Built-in) | DOB | Date of Birth | Employee Date of Birth | Date of Birth |
| **`ZDE_DATE_JOINED`**| `DATS` (Built-in) | Join Date | Date Joined | Employee Joining Date | Date Joined |
| **`ZDE_BASIC_PAY`** | `ZDOM_AMOUNT` | Basic Pay | Basic Salary | Employee Basic Salary | Basic Salary |
| **`ZDE_ALLOWANCES`**| `ZDOM_AMOUNT` | Allowances | Allowances | Total Allowances | Allowances |
| **`ZDE_DEDUCTIONS`**| `ZDOM_AMOUNT` | Deductions | Deductions | Total Deductions | Deductions |
| **`ZDE_NET_SALARY`**| `ZDOM_AMOUNT` | Net Salary | Net Salary | Employee Net Salary | Net Salary |
| **`ZDE_DEPT_NAME`** | `CHAR50` (Built-in) | Dept Name | Department Name | Department Description| Department Name |
| **`ZDE_COST_CENTER`**| `CHAR10` (Built-in) | Cost Ctr | Cost Center | Assigned Cost Center | Cost Center |
| **`ZDE_LOCATION`**  | `CHAR30` (Built-in) | Location | Location | Physical Location | Location |

---

## 3. Database Tables (`SE11` / ADT DDL Source)

All custom database tables are structured with client-dependency (`MANDT`), technical settings, and foreign key validations.

### 3.1. `ZEMP_DEPT` (Department Master Table)
Stores organization departments. Serves as the foreign key verification table for employee assignments.

#### ADT DDIC Source Definition:
```abap
@EndUserText.label : 'Department Master Table'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zemp_dept {
  key mandt   : mandt not null;
  key dept_id : zde_dept_id not null;
  dept_name   : zde_dept_name;
  cost_center : zde_cost_center;
  location    : zde_location;
}
```

#### Technical Settings:
* **Delivery Class:** `C` (Customizing table, maintenance only by system admin)
* **Data Class:** `APPL0` (Master data, transparent tables)
* **Size Category:** `0` (0 to 10,000 records)
* **Buffering:** Fully Buffered (enables instant read access across the application server).

---

### 3.2. `ZEMP_MASTER` (Employee Master Table)
Central core table holding active employee biographical data.

#### ADT DDIC Source Definition:
```abap
@EndUserText.label : 'Employee Master Table'
@AbapCatalog.enhancement.category : #EXTENSIBLE_CHARACTER_NUMERIC
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #ALLOWED
define table zemp_master {
  key mandt   : mandt not null;
  key emp_id  : zde_emp_id not null;
  first_name  : zde_firstname;
  last_name   : zde_lastname;
  @AbapCatalog.foreignKey.label : 'Department FK'
  @AbapCatalog.foreignKey.keyType : #NON_KEY
  @AbapCatalog.foreignKey.screenCheck : true
  dept_id     : zde_dept_id
    with foreign key [0..*,1] zemp_dept
      where mandt = zemp_master.mandt
        and dept_id = zemp_master.dept_id;
  dob         : zde_dob;
  date_joined : zde_date_joined;
  status      : zde_status;
  created_by  : syuname;
  created_on  : sytatum;
}
```

#### Technical Settings & Foreign Keys:
* **Delivery Class:** `A` (Application table - master and transaction data)
* **Data Class:** `APPL0` (Master data)
* **Size Category:** `1` (10,000 to 100,000 records)
* **Buffering:** Buffering not allowed (ensures transactional consistency during live updates).
* **Foreign Key Relationship:** `ZEMP_MASTER-DEPT_ID` points to `ZEMP_DEPT-DEPT_ID` (Cardinality `1:N`).

---

### 3.3. `ZEMP_SALARY` (Employee Salary Details Table)
Houses employee payroll figures. Explicitly defines currency reference fields to comply with SAP DDIC integrity rules.

#### ADT DDIC Source Definition:
```abap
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
```

#### Technical Settings & Reference Fields:
* **Delivery Class:** `A` (Application table)
* **Data Class:** `APPL1` (Transaction data)
* **Size Category:** `1`
* **Reference Table & Field:** For `BASIC_PAY`, `ALLOWANCES`, `DEDUCTIONS`, and `NET_SALARY`, the reference table is `ZEMP_SALARY` and reference field is `CURR_CODE`.

---

## 4. Structures (`SE11` / ADT DDL Source)

Structures are non-transparent objects used for internal table definitions, ALV grids, and Smart Form interfaces.

### 4.1. `ZEMP_S_ALV_EMP` (ALV Output Structure for Search Report)
Consolidates fields from `ZEMP_MASTER`, `ZEMP_DEPT`, and `ZEMP_SALARY` into a flat structure for optimized ALV display.

```abap
@EndUserText.label : 'ALV Display Structure for Employee Search'
@AbapCatalog.enhancement.category : #CAN_BE_ENHANCED
define structure zemp_s_alv_emp {
  emp_id      : zde_emp_id;
  first_name  : zde_firstname;
  last_name   : zde_lastname;
  dept_id     : zde_dept_id;
  dept_name   : zde_dept_name;
  location    : zde_location;
  date_joined : zde_date_joined;
  status      : zde_status;
  curr_code   : waers;
  @Semantics.amount.currencyCode : 'zemp_s_alv_emp.curr_code'
  net_salary  : zde_net_salary;
}
```

---

### 4.2. `ZEMP_S_PAYSLIP` (Smart Form Payslip Interface Structure)
Strictly defines the structured parameter passed from the driver program into the Smart Form function module.

```abap
@EndUserText.label : 'Smart Form Interface Structure for Payslip'
@AbapCatalog.enhancement.category : #CAN_BE_ENHANCED
define structure zemp_s_payslip {
  emp_id      : zde_emp_id;
  full_name   : char80;
  dept_name   : zde_dept_name;
  cost_center : zde_cost_center;
  pay_period  : char20;
  curr_code   : waers;
  @Semantics.amount.currencyCode : 'zemp_s_payslip.curr_code'
  basic_pay   : zde_basic_pay;
  @Semantics.amount.currencyCode : 'zemp_s_payslip.curr_code'
  allowances  : zde_allowances;
  @Semantics.amount.currencyCode : 'zemp_s_payslip.curr_code'
  deductions  : zde_deductions;
  @Semantics.amount.currencyCode : 'zemp_s_payslip.curr_code'
  net_salary  : zde_net_salary;
}
```

---

## 5. Database Views (`SE11`)

### 5.1. `ZEMP_V_EMP_DEPT` (Database View)
A high-performance inner-join view created at the database level to fetch Employee and Department info without writing nested `SELECT` loops in ABAP.

* **View Type:** Database View
* **Tables:** `ZEMP_MASTER`, `ZEMP_DEPT`
* **Join Conditions:**
  `ZEMP_MASTER-MANDT` = `ZEMP_DEPT-MANDT`  
  `ZEMP_MASTER-DEPT_ID` = `ZEMP_DEPT-DEPT_ID`

#### View Fields:
| View Field | Table | Field |
| :--- | :--- | :--- |
| `MANDT` | `ZEMP_MASTER` | `MANDT` |
| `EMP_ID` | `ZEMP_MASTER` | `EMP_ID` |
| `FIRST_NAME`| `ZEMP_MASTER` | `FIRST_NAME`|
| `LAST_NAME` | `ZEMP_MASTER` | `LAST_NAME` |
| `DEPT_ID` | `ZEMP_MASTER` | `DEPT_ID` |
| `DEPT_NAME` | `ZEMP_DEPT` | `DEPT_NAME` |
| `COST_CENTER`| `ZEMP_DEPT` | `COST_CENTER`|
| `STATUS` | `ZEMP_MASTER` | `STATUS` |

---

## 6. Lock Objects (`SE11`)

To guarantee data integrity and eliminate race conditions when maintaining employee data in dialog transactions, a custom lock object is established.

### 6.1. `EZEMP_MASTER`
* **Primary Table:** `ZEMP_MASTER`
* **Lock Mode:** Exclusive Lock (`E` - Cumulation possible by the same lock owner)
* **Lock Parameter:** `EMP_ID`

#### Generated Function Modules (Created automatically by SAP upon activation):
1. **`ENQUEUE_EZEMP_MASTER`**: Sets the exclusive lock on the specific `EMP_ID`.
2. **`DEQUEUE_EZEMP_MASTER`**: Releases the exclusive lock.

---

## 7. Message Class (`SE91`)

All error handling, success messages, and user warnings are centralized in a custom message class to maintain multilingual capability and clean code separation.

### Message Class: `ZEMP_MSG`

| Message No | Message Text | Type (Typical) | Explanation / Placeholder Usage |
| :--- | :--- | :--- | :--- |
| **`000`** | `&1 &2 &3 &4` | `S`, `E`, `W`, `I`| Generic placeholder message for dynamic output. |
| **`001`** | `Employee &1 successfully registered.` | `S` (Success) | `&1` = Employee ID. |
| **`002`** | `Employee &1 master data successfully updated.` | `S` (Success) | `&1` = Employee ID. |
| **`003`** | `Employee &1 successfully deleted.` | `S` (Success) | `&1` = Employee ID. |
| **`004`** | `Employee &1 already exists in the system.` | `E` (Error) | Triggered during pre-registration check. |
| **`005`** | `Employee &1 does not exist.` | `E` (Error) | Triggered during update/delete/payslip fetch. |
| **`006`** | `Department &1 does not exist in master table.`| `E` (Error) | `&1` = Department ID. Foreign key check failure. |
| **`007`** | `Please enter a valid Date of Birth.` | `E` (Error) | Triggered if employee age < 18 or future date. |
| **`008`** | `Salary details for employee &1 updated.` | `S` (Success) | `&1` = Employee ID. |
| **`009`** | `Lock on employee &1 failed. Being edited by &2.`| `E` (Error) | `&1` = Employee ID, `&2` = User holding lock. |
| **`010`** | `No employee records found matching selection.` | `I` / `W` | Displayed when ALV report yields empty results. |
| **`011`** | `Department &1 successfully saved.` | `S` (Success) | `&1` = Department ID. |
| **`012`** | `Mandatory fields are missing. Please complete.` | `E` (Error) | Screen validation error. |
| **`013`** | `Smart Form generation failed for employee &1.` | `E` (Error) | `&1` = Employee ID. |
| **`014`** | `Employee &1 is inactive. Action not allowed.` | `E` (Error) | Status validation check. |

---
*End of Phase 2 Deliverable. Awaiting stakeholder approval to proceed to Phase 3.*
