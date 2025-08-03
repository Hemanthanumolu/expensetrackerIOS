import SwiftUI
import CoreData

@available(iOS 13.0, *)
struct MonthlyExpenseDetailView: View {
    @Environment(\.managedObjectContext)
    var context: NSManagedObjectContext
    
    let month: String
    let totalAmount: Double
    @State private var categoriesSum: [CategorySum] = []
    
    var body: some View {
        VStack {
            if categoriesSum.isEmpty {
                Text("No category data available")
                    .font(.headline)
                    .padding()
            } else {
                List {
                    Section(header: Text("Total: \(totalAmount.formattedCurrencyText)").font(.headline)) {
                        ForEach(categoriesSum) { categorySum in
                            CategoryRowView(category: categorySum.category, sum: categorySum.sum)
                        }
                    }
                }
            }
        }
        .navigationBarTitle(month)
        .onAppear(perform: fetchCategorySums)
    }
    
    private func fetchCategorySums() {
        let request = NSFetchRequest<ExpenseLog>(entityName: ExpenseLog.entity().name ?? "ExpenseLog")
        
        // Create date formatter to match the month string
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMMM yyyy"
        
        // Get the start and end date for the selected month
        if let date = dateFormatter.date(from: month) {
            let calendar = Calendar.current
            let components = calendar.dateComponents([.year, .month], from: date)
            if let startDate = calendar.date(from: components),
               let endDate = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startDate) {
                
                // Create predicate for the date range
                let predicate = NSPredicate(format: "date >= %@ AND date <= %@", startDate as NSDate, endDate as NSDate)
                request.predicate = predicate
                
                context.perform {
                    do {
                        let results = try request.execute()
                        var categoryTotals: [Category: Double] = [:]
                        
                        // Calculate totals for each category
                        for expense in results {
                            let category = expense.categoryEnum
                            categoryTotals[category, default: 0] += expense.amount?.doubleValue ?? 0
                        }
                        
                        // Convert to CategorySum array
                        self.categoriesSum = categoryTotals.map { category, sum in
                            CategorySum(sum: sum, category: category)
                        }.sorted { $0.sum > $1.sum }
                    } catch {
                        print("Failed to fetch category sums: \(error.localizedDescription)")
                    }
                }
            }
        }
    }
}

@available(iOS 13.0, *)
struct MonthlyExpensesView: View {
    @Environment(\.managedObjectContext)
    var context: NSManagedObjectContext
    
    @State private var monthlyExpenses: [(month: String, total: Double)] = []
    
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .edgesIgnoringSafeArea(.all)
            
            ScrollView {
                VStack(spacing: 20) {
                    // Logo Section
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.2))
                            .frame(width: 100, height: 100)
                        
                        Image(systemName: "chart.bar.fill")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 50, height: 50)
                            .foregroundColor(.blue)
                    }
                    .padding(.top, 20)
                    
                    Text("Monthly Overview")
                        .font(.headline)
                        .fontWeight(.bold)
                        .padding(.bottom, 10)
                    
                    // Content
                    if monthlyExpenses.isEmpty {
                        Text("No monthly expenses data available")
                            .font(.headline)
                            .padding()
                        Spacer()
                    } else {
                        VStack(spacing: 0) {
                            ForEach(monthlyExpenses, id: \.month) { expense in
                                NavigationLink(
                                    destination: MonthlyExpenseDetailView(
                                        month: expense.month,
                                        totalAmount: expense.total
                                    )
                                ) {
                                    HStack {
                                        Text(expense.month)
                                            .font(.subheadline)
                                            .foregroundColor(.primary)
                                        Spacer()
                                        Text(expense.total.formattedCurrencyText)
                                            .font(.headline)
                                            .foregroundColor(.blue)
                                    }
                                    .padding()
                                    .background(Color(.systemBackground))
                                }
                                Divider()
                            }
                        }
                        .background(Color(.systemBackground))
                        .cornerRadius(10)
                        .padding(.horizontal)
                    }
                }
            }
        }
        .navigationBarTitle("Monthly Expenses")
        .onAppear(perform: fetchMonthlyExpenses)
    }
    
    private func fetchMonthlyExpenses() {
        ExpenseLog.fetchMonthlyExpenses(context: context) { results in
            self.monthlyExpenses = results.sorted { $0.month > $1.month }
        }
    }
}

#if DEBUG
@available(iOS 13.0, *)
struct MonthlyExpensesView_Previews: PreviewProvider {
    static var previews: some View {
        let stack = CoreDataStack(containerName: "ExpenseTracker")
        return NavigationView {
            MonthlyExpensesView()
                .environment(\.managedObjectContext, stack.viewContext)
        }
    }
}
#endif 
