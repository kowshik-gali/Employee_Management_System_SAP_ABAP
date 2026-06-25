# SAP ABAP Employee Management System (EMS)

A complete Employee Management System built on **SAP NetWeaver 7.5 / SAP S/4HANA** architecture using SAP ABAP.

## 📋 Project Overview

This enterprise-grade SAP ABAP solution manages the complete employee lifecycle including registration, updates, deletion, department management, salary processing, and payslip generation.

## 🏗️ Architecture

**3-Tier Client/Server Architecture:**
- **Presentation Layer:** SAP GUI / NetWeaver Business Client / Selection Screens / ALV
- **Application Layer:** ABAP NetWeaver 7.5 Application Server (Dialog & Batch)
- **Database Layer:** SAP HANA / Oracle / Any supported DB

## 🚀 Key Features

| Module | Description |
|--------|-------------|
| **Department Management** | CRUD operations with test data generation |
| **Employee Registration/Update/Delete** | Module pool program with screen painter (SAP GUI) |
| **Employee Search ALV Report** | Interactive ALV Grid with filtering, sorting, and export |
| **Salary Management** | Payroll calculation with function modules and validation |
| **Payslip Generation** | SmartForms-based payslip printing with custom layout |

## 📁 Project Structure

```
├── 01_Project_Blueprint_and_Architecture.md   # Complete architecture docs
├── 02_Data_Dictionary_Objects.md              # Tables, views, lock objects
├── 03_Department_Management_and_TestData.md   # Dept CRUD + test data
├── 04_Employee_Registration_Update_Delete.md  # Module pool program
├── 05_Employee_Search_ALV_Report.md           # ALV report implementation
├── 06_Salary_Management_and_SmartForms.md     # Payroll + SmartForms
├── sap_ems_simulation.py                      # Python simulation
├── sap_execution_output.txt                   # Sample execution logs
└── zemp_mgmt/                                 # ABAP source code
    ├── dictionary/           # DDIC objects (tables, views, locks)
    ├── function_groups/      # Business logic (Z_EMP_FG_CORE)
    ├── message_class/        # Messages (Z_EMP_MSG)
    ├── programs/             # Module pools & reports
    ├── screens/              # Dynpro screens
    ├── smartforms/           # Payslip form (Z_EMP_SF_PAYSLIP)
    └── transactions/         # T-codes (Z_EMP_TCODES)
```

## 🛠️ Technologies Used

- **SAP ABAP** (OO ABAP, Module Pool, ALV, SmartForms)
- **SAP NetWeaver 7.5 / S/4HANA**
- **Data Dictionary** (Transparent Tables, Views, Lock Objects, Search Helps)
- **Function Modules** (Business Logic Encapsulation)
- **Module Pool Programming** (Dialog Programming)
- **SmartForms** (Document Generation)
- **Python** (Simulation & Testing)

## 📖 Documentation

- [Project Blueprint & Architecture](01_Project_Blueprint_and_Architecture.md)
- [Data Dictionary Objects](02_Data_Dictionary_Objects.md)
- [Department Management & Test Data](03_Department_Management_and_TestData.md)
- [Employee Registration/Update/Delete](04_Employee_Registration_Update_Delete.md)
- [Employee Search ALV Report](05_Employee_Search_ALV_Report.md)
- [Salary Management & SmartForms](06_Salary_Management_and_SmartForms.md)

## 🔗 Related Projects

- [Inventory Management System (SAP ABAP)](https://github.com/kowshik-gali/Inventory_Management_System_SAP_ABAP)
- [Library Management System (SAP ABAP)](https://github.com/kowshik-gali/Library_Management_System_SAP_ABAP)

## 👨‍💻 Author

**Kowshik Gali**  
Data Analyst & SAP Developer  
🔗 [Portfolio](https://kowshikgali.netlify.app/) | 💼 [LinkedIn](https://linkedin.com/in/kowshik-gali) | 📧 veravenkatakowshikgali@gmail.com