using System.Collections.Specialized;
using System.ComponentModel;
using System.Windows;
using RockayCompanion.ViewModels;

namespace RockayCompanion;

public partial class MainWindow : Window
{
    private readonly MainViewModel _viewModel = new();
    private bool _closing;

    public MainWindow()
    {
        InitializeComponent();
        DataContext = _viewModel;
        // View-only concern: keep the newest log line in view.
        ((INotifyCollectionChanged)_viewModel.Log).CollectionChanged += (_, e) =>
        {
            if (e.Action == NotifyCollectionChangedAction.Add && e.NewItems?[0] is { } item)
            {
                LogList.ScrollIntoView(item);
            }
        };
    }

    protected override async void OnClosing(CancelEventArgs e)
    {
        if (_closing)
        {
            return;
        }
        // Stop cleanly (and restore the guest career if the game is closed) before the window goes.
        e.Cancel = true;
        _closing = true;
        await _viewModel.DisposeAsync();
        Close();
    }
}
