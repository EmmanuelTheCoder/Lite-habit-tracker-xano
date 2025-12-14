// Delete a habit (must be owner)
query "habits/delete" verb=POST {
  api_group = "habits"
  auth = "user"

  input {
    // Habit id to delete
    int habit_id
  }

  stack {
    db.get habits {
      field_name = "id"
      field_value = $input.habit_id
    } as $habit
  
    precondition ($habit != null && $habit.user_id == $auth.id) {
      error_type = "accessdenied"
      error = "Not authorized to delete this habit"
    }
  
    db.del habits {
      field_name = "id"
      field_value = $input.habit_id
    }
  }

  response = {deleted: true}
}