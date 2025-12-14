// Get stats for a habit (current streak, completion rate, total completions)
query "habits/stats" verb=GET {
  api_group = "habits"
  auth = "user"

  input {
    // Habit id
    int habit_id
  
    int? period_days?=30
  }

  stack {
    db.get habits {
      field_name = "id"
      field_value = $input.habit_id
    } as $habit
  
    precondition ($habit != null) {
      error_type = "inputerror"
      error = "Habit not found"
    }
  
    precondition ($habit.user_id == $auth.id) {
      error_type = "accessdenied"
      error = "Not authorized to view stats for this habit"
    }
  
    function.run "habits/calc_stats" {
      input = {
        habit_id   : $input.habit_id
        user_id    : $auth.id
        period_days: $input.period_days
      }
    } as $stats
  }

  response = $stats
}