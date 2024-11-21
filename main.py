import click
from dbt.cli.main import dbtRunner
from dotenv import load_dotenv


def run_dbt_command(command, project_dir, *args):
    """Helper function to run dbt commands using dbtRunner."""
    # Constructing the dbt command arguments
    cmd = [*command, "--project-dir", project_dir] + list(args)

    # Running the dbt command
    runner = dbtRunner()
    result = runner.invoke(cmd)

    if result.success:
        click.echo(f"Successfully ran: {' '.join(cmd)}")
    else:
        click.echo(f"Failed to run: {' '.join(cmd)}")
        raise Exception(result)


@click.command(
    context_settings=dict(ignore_unknown_options=True, allow_extra_args=True)
)
@click.option(
    "--project-dir",
    default="src/home_data_mart",
    help="Location of the dbt project directory.",
)
@click.option(
    "--all",
    "-a",
    is_flag=True,
    help="Run dbt debug, dbt source freshness, and dbt build in sequence.",
)
@click.option(
    "--env",
    "-e",
    default="src/.env",
    help="Location of the .env file",
)
@click.argument("dbt_command", required=False, nargs=-1)
@click.pass_context
def dbt_runner(ctx, all, project_dir, env, dbt_command):
    """
    A DBT runner script using Click and dbt's API.
    Either runs the --all flag for debug, freshness, and build, or runs a
    specified dbt_command.
    """
    # Collect additional DBT CLI arguments from Click's context
    additional_args = ctx.args

    load_dotenv(env)

    try:
        if all:
            # If --all flag is passed, run the full suite
            click.echo("Running dbt debug...")
            run_dbt_command(["debug"], project_dir)

            click.echo("Running dbt source freshness...")
            run_dbt_command(["source", "freshness", "-s", "source:*"], project_dir)

            click.echo("Running dbt build...")
            run_dbt_command(["build"], project_dir, *additional_args)
        else:
            if not dbt_command:
                click.echo("You must specify a dbt command if --all is not used.")
                return

            # Run the specified dbt command
            click.echo(f"Running dbt {dbt_command}...")

            run_dbt_command(list(dbt_command), project_dir, *additional_args)
    except Exception as e:
        click.echo(f"Error running dbt command: {e}", err=True)
        exit(1)


if __name__ == "__main__":
    dbt_runner()