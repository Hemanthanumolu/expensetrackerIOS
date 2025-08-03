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
                    
                    Image(systemName: category.systemImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 40, height: 40)
                        .foregroundColor(category.color)
                }
                
                Text(category.rawValue)
                    .font(.headline)
                
                Text(totalAmount.formattedCurrencyText)
                    .font(.title)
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

#if DEBUG
@available(iOS 13.0, *)
struct CategoryDetailView_Previews: PreviewProvider {
    static var previews: some View {
        let stack = CoreDataStack(containerName: "ExpenseTracker")
        return NavigationView {
            CategoryDetailView(category: .food, totalAmount: 1000.0)
                .environment(\.managedObjectContext, stack.viewContext)
        }
    }
}
#endif 