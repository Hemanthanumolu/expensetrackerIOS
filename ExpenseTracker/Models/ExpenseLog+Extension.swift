//
//  ExpenseLog+Extension.swift
//  ExpenseTracker
//
//  Created by Alfian Losari on 19/04/20.
//  Copyright © 2020 Alfian Losari. All rights reserved.
//
import Foundation
import CoreData

extension ExpenseLog {
    
    var categoryEnum: Category {
        Category(rawValue: category ?? "") ?? .other
    }
    
    var dateText: String {
        Utils.dateFormatter.localizedString(for: date ?? Date(), relativeTo: Date())
    }
    
    var nameText: String {
        name ?? ""
    }
    
    var amountText: String {
        Utils.numberFormatter.string(from: NSNumber(value: amount?.doubleValue ?? 0)) ?? ""
    }
    
    // Fetch total expenses per category
    static func fetchAllCategoriesTotalAmountSum(context: NSManagedObjectContext, completion: @escaping ([(sum: Double, category: Category)]) -> ()) {
        let keypathAmount = NSExpression(forKeyPath: \ExpenseLog.amount)
        let expression = NSExpression(forFunction: "sum:", arguments: [keypathAmount])
        
        let sumDesc = NSExpressionDescription()
        sumDesc.expression = expression
        sumDesc.name = "sum"
        sumDesc.expressionResultType = .decimalAttributeType
        
        let request = NSFetchRequest<NSFetchRequestResult>(entityName: ExpenseLog.entity().name ?? "ExpenseLog")
        request.returnsObjectsAsFaults = false
        request.propertiesToGroupBy = ["category"]
        request.propertiesToFetch = [sumDesc, "category"]
        request.resultType = .dictionaryResultType
        
        context.perform {
            do {
                let results = try request.execute()
                let data = results.compactMap { (result) -> (Double, Category)? in
                    guard let resultDict = result as? [String: Any],
                          let amount = resultDict["sum"] as? Double,
                          let categoryKey = resultDict["category"] as? String,
                          let category = Category(rawValue: categoryKey) else {
                        return nil
                    }
                    return (amount, category)
                }
                completion(data)
            } catch {
                print("Failed to fetch category expenses: \(error.localizedDescription)")
                completion([])
            }
        }
    }
    
    // Fetch total expenses per month
    static func fetchMonthlyExpenses(context: NSManagedObjectContext, completion: @escaping ([(month: String, total: Double)]) -> ()) {
        let request = NSFetchRequest<ExpenseLog>(entityName: ExpenseLog.entity().name ?? "ExpenseLog")
        request.sortDescriptors = [NSSortDescriptor(keyPath: \ExpenseLog.date, ascending: false)]
        
        context.perform {
            do {
                let results = try request.execute()
                var monthlyData: [String: Double] = [:]
                
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "MMMM yyyy"
                
                for expense in results {
                    if let date = expense.date {
                        let monthKey = dateFormatter.string(from: date)
                        monthlyData[monthKey, default: 0] += expense.amount?.doubleValue ?? 0
                    }
                }
                
                let sortedData = monthlyData.map { (month: $0.key, total: $0.value) }
                    .sorted { $0.month > $1.month }
                
                completion(sortedData)
            } catch {
                print("Failed to fetch monthly expenses: \(error.localizedDescription)")
                completion([])
            }
        }
    }
    
    // Generate predicate for filtering expenses by category and search text
    static func predicate(with categories: [Category], searchText: String) -> NSPredicate? {
        var predicates = [NSPredicate]()
        
        if !categories.isEmpty {
            let categoriesString = categories.map { $0.rawValue }
            predicates.append(NSPredicate(format: "category IN %@", categoriesString))
        }
        
        if !searchText.isEmpty {
            predicates.append(NSPredicate(format: "name CONTAINS[cd] %@", searchText.lowercased()))
        }
        
        return predicates.isEmpty ? nil : NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
    }
}
