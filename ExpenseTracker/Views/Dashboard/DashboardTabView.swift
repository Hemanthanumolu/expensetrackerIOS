//
//  DashboardTabView.swift
//  ExpenseTracker
//
//  Created by Alfian Losari on 19/04/20.
//  Copyright © 2020 Alfian Losari. All rights reserved.
//

import SwiftUI
import CoreData

@available(iOS 13.0, *)
struct CategoryDetailView: View {
    @Environment(\.managedObjectContext)
    var context: NSManagedObjectContext
    
    let category: Category
    let totalAmount: Double
    @State private var expenses: [ExpenseLog] = []
    
    var body: some View {
        VStack {
            // Header with category info
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(category.color)
                        .frame(width: 80, height: 80)
                        .opacity(0.2)
                    
                    Image(systemName: category.systemNameIcon)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 40, height: 40)
                        .foregroundColor(category.color)
                }
                
                Text(category.rawValue)
                    .font(.headline)
                
                Text(totalAmount.formattedCurrencyText)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(category.color)
            }
            .padding(.vertical)
            
            // List of expenses
            if expenses.isEmpty {
                Text("No expenses found")
                    .font(.headline)
                    .foregroundColor(.secondary)
                    .padding()
                Spacer()
            } else {
                List {
                    ForEach(expenses, id: \.self) { expense in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(expense.nameText)
                                .font(.headline)
                            
                            HStack {
                                Text(expense.dateText)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(expense.amountText)
                                    .font(.headline)
                                    .foregroundColor(category.color)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationBarTitle("\(category.rawValue) Expenses")
        .onAppear(perform: fetchExpenses)
    }
    
    private func fetchExpenses() {
        let request = NSFetchRequest<ExpenseLog>(entityName: ExpenseLog.entity().name ?? "ExpenseLog")
        request.predicate = NSPredicate(format: "category == %@", category.rawValue)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \ExpenseLog.date, ascending: false)]
        
        context.perform {
            do {
                self.expenses = try request.execute()
            } catch {
                print("Failed to fetch expenses: \(error.localizedDescription)")
            }
        }
    }
}

struct DashboardTabView: View {
    
    @Environment(\.managedObjectContext)
    var context: NSManagedObjectContext
    
    @State var totalExpenses: Double?
    @State var categoriesSum: [CategorySum]?
    
    var body: some View {
        NavigationView {
            if #available(iOS 14.0, *) {
                VStack(spacing: 0) {
                    VStack(spacing: 4) {
                        if totalExpenses != nil {
                            Text("Total expenses")
                                .font(.headline)
                            if totalExpenses != nil {
                                Text(totalExpenses!.formattedCurrencyText)
                                    .font(.largeTitle)
                            }
                        }
                    }
                    
                    if categoriesSum != nil {
                        if totalExpenses != nil && totalExpenses! > 0 {
                            PieChartView(
                                data: categoriesSum!.map { ($0.sum, $0.category.color) },
                                style: Styles.pieChartStyleOne,
                                form: CGSize(width: 300, height: 240),
                                dropShadow: false
                            )
                        }
                        
                        Divider()
                        
                        List {
                            NavigationLink(destination: MonthlyExpensesView()) {
                                Text("View Monthly Expenses")
                                    .font(.headline)
                            }
                            
                            Text("Category Breakdown").font(.headline)
                            ForEach(self.categoriesSum!) { categorySum in
                                NavigationLink(
                                    destination: CategoryDetailView(
                                        category: categorySum.category,
                                        totalAmount: categorySum.sum
                                    )
                                ) {
                                    CategoryRowView(category: categorySum.category, sum: categorySum.sum)
                                }
                            }
                        }
                    }
                    
                    if totalExpenses == nil && categoriesSum == nil {
                        Text("No expenses data\nPlease add your expenses from the logs tab")
                            .multilineTextAlignment(.center)
                            .font(.headline)
                            .padding(.horizontal)
                    }
                }
                .padding(.top)
                .onAppear(perform: fetchTotalSums)
                .navigationTitle("Dashboard")
            } else {
                // Fallback on earlier versions
            }
        }
    }
    
    func fetchTotalSums() {
        ExpenseLog.fetchAllCategoriesTotalAmountSum(context: self.context) { (results) in
            guard !results.isEmpty else { return }
            
            let totalSum = results.map { $0.sum }.reduce(0, +)
            self.totalExpenses = totalSum
            self.categoriesSum = results.map({ (result) -> CategorySum in
                return CategorySum(sum: result.sum, category: result.category)
            })
        }
    }
}

struct CategorySum: Identifiable, Equatable {
    let sum: Double
    let category: Category
    
    var id: String { "\(category)\(sum)" }
}

struct DashboardTabView_Previews: PreviewProvider {
    static var previews: some View {
        DashboardTabView()
    }
}
